import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:file_picker/file_picker.dart';
import '../services/autofill_service.dart';
import '../services/auth_manager.dart';
import '../config/api_config.dart';
import '../widgets/autofill_dialog.dart';

class WebViewScreen extends StatefulWidget {
  final String url;
  final String title;

  const WebViewScreen({
    super.key,
    required this.url,
    required this.title,
  });

  @override
  State<WebViewScreen> createState() => _WebViewScreenState();
}

class _WebViewScreenState extends State<WebViewScreen> {
  late final WebViewController _controller;
  bool _isLoading = true;
  double _loadingProgress = 0;
  bool _isAutoFillingAll = false;

  Completer<String>? _fieldsCompleter;

  // Store suggestions in memory (fieldId -> list of suggestions)
  Map<String, List<String>> _cachedSuggestions = {};

  // Uploaded profile documents (fieldName -> {url, originalName, mimeType, ...})
  Map<String, Map<String, dynamic>> _uploadedFiles = {};

  // Desktop view toggle
  bool _isDesktopMode = false;
  static const _desktopUserAgent =
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) '
      'AppleWebKit/537.36 (KHTML, like Gecko) '
      'Chrome/124.0.0.0 Safari/537.36';

  // Labels + icons for each document field
  static const _docMeta = {
    'aadhaarFront':   ('Aadhaar Front',             Icons.credit_card_rounded,         false),
    'aadhaarBack':    ('Aadhaar Back',               Icons.credit_card_outlined,        false),
    'pan':            ('PAN Card',                   Icons.assignment_ind_rounded,      false),
    'tenth':          ('10th Marksheet',             Icons.school_rounded,              false),
    'twelfth':        ('12th Marksheet',             Icons.school_outlined,             false),
    'graduation':     ('Graduation Certificate',     Icons.workspace_premium_rounded,   false),
    'postGraduation': ('Post Graduation Certificate',Icons.workspace_premium_outlined,  false),
    'photo':          ('Passport Photo',             Icons.portrait_rounded,            true),
    'englishSignature':('English Signature',         Icons.draw_rounded,                true),
    'hindiSignature': ('Hindi Signature',            Icons.edit_rounded,                true),
  };

  @override
  void initState() {
    super.initState();
    _loadProfileDocuments();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted);
    
    _controller
      ..addJavaScriptChannel(
        'AutofillChannel',
        onMessageReceived: (JavaScriptMessage message) {
          _handleAutofillRequest(message.message);
        },
      )
      ..addJavaScriptChannel(
        'FieldsChannel',
        onMessageReceived: (JavaScriptMessage message) {
          if (_fieldsCompleter != null && !_fieldsCompleter!.isCompleted) {
            _fieldsCompleter!.complete(message.message);
          }
        },
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (String url) {
            setState(() {
              _isLoading = true;
              _loadingProgress = 0;
            });
          },
          onProgress: (int progress) {
            setState(() {
              _loadingProgress = progress / 100;
            });
          },
          onPageFinished: (String url) {
            setState(() {
              _isLoading = false;
            });
            if (_isDesktopMode) _injectDesktopViewport();
            _injectAutofillScript();
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.url));

    // Android-only: intercept file inputs with our profile document picker
    if (_controller.platform is AndroidWebViewController) {
      (_controller.platform as AndroidWebViewController)
          .setOnShowFileSelector(_pickProfileDocument);
    }
  }

  /// After the WebView assigns the file to the input, fire `change` / `input`
  /// events so that custom-styled file-upload UIs (React dropzones, etc.)
  /// update their displayed filename.
  void _notifyFileInputChanged(String? inputSelector) {
    final sel = inputSelector ?? 'input[type="file"]';
    _controller.runJavaScript('''
      (function() {
        var inputs = document.querySelectorAll('$sel');
        inputs.forEach(function(inp) {
          inp.dispatchEvent(new Event('change', { bubbles: true }));
          inp.dispatchEvent(new Event('input',  { bubbles: true }));
        });
      })();
    ''');
  }

  // ── Load uploaded profile documents ─────────────────────────────────────────

  Future<void> _loadProfileDocuments() async {
    try {
      final cookie = AuthManager.getAuthCookie();
      if (cookie == null) return;
      final response = await http.get(
        Uri.parse(ApiConfig.profileDataEndpoint),
        headers: {'Cookie': cookie},
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        if (data['success'] == true && data['data'] != null) {
          final raw = (data['data'] as Map<String, dynamic>)['uploadedFiles'];
          if (raw is Map) {
            final files = <String, Map<String, dynamic>>{};
            raw.forEach((k, v) {
              if (v is Map) files[k as String] = Map<String, dynamic>.from(v);
            });
            if (mounted) setState(() => _uploadedFiles = files);
          }
        }
      }
    } catch (e) {
      debugPrint('[WebView] _loadProfileDocuments error: $e');
    }
  }

  // ── File selector interceptor ────────────────────────────────────────────────

  Future<List<String>> _pickProfileDocument(
      FileSelectorParams params) async {
    if (!mounted) return [];

    // Build the list of matching profile documents
    final accepts = params.acceptTypes;
    final wantImage = accepts.isEmpty ||
        accepts.any((t) => t.startsWith('image') || t == '*/*' || t == '*');
    final wantPdf = accepts.isEmpty ||
        accepts.any((t) =>
            t.contains('pdf') || t == '*/*' || t == '*' || t == 'application/*');

    final available = <_PickableDoc>[];
    _uploadedFiles.forEach((field, info) {
      final meta = _docMeta[field];
      if (meta == null) return;
      final isImage = meta.$3;
      if (isImage && !wantImage) return;
      if (!isImage && !wantPdf) return;
      final rawUrl = info['url'] as String? ?? info['path'] as String?;
      if (rawUrl == null) return;
      final url = rawUrl.startsWith('http')
          ? rawUrl
          : '${ApiConfig.baseUrl}${rawUrl.startsWith('/') ? '' : '/'}$rawUrl';
      available.add(_PickableDoc(
        field: field,
        label: meta.$1,
        icon: meta.$2,
        isImage: isImage,
        url: url,
        originalName:
            info['originalName'] as String? ?? '$field.${isImage ? 'jpg' : 'pdf'}',
      ));
    });

    // Show source-picker sheet
    final source = await showModalBottomSheet<_FileSource>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _FileSourceSheet(
        profileDocCount: available.length,
        accepts: accepts,
      ),
    );
    if (source == null || !mounted) return [];

    if (source == _FileSource.device) {
      return _pickFromDevice(accepts);
    } else {
      return _pickFromProfile(available);
    }
  }

  // ── Pick from device file system ─────────────────────────────────────────────

  Future<List<String>> _pickFromDevice(List<String> accepts) async {
    try {
      // Map MIME accept types to FilePicker type
      final wantImage = accepts.any((t) => t.startsWith('image'));
      final wantPdf   = accepts.any((t) => t.contains('pdf'));

      FileType fileType;
      List<String>? allowedExt;
      if (wantImage && !wantPdf) {
        fileType = FileType.image;
      } else if (wantPdf && !wantImage) {
        fileType    = FileType.custom;
        allowedExt  = ['pdf'];
      } else {
        fileType = FileType.any;
      }

      final result = await FilePicker.platform.pickFiles(
        type: fileType,
        allowedExtensions: allowedExt,
        withData: false,
        withReadStream: false,
      );

      if (result != null && result.files.isNotEmpty) {
        final path = result.files.first.path;
        if (path != null) {
          Future.delayed(const Duration(milliseconds: 300), () {
            if (mounted) _notifyFileInputChanged(null);
          });
          return [Uri.file(path).toString()];
        }
      }
    } catch (e) {
      debugPrint('[WebView] _pickFromDevice error: $e');
    }
    return [];
  }

  // ── Pick from uploaded profile documents ─────────────────────────────────────

  Future<List<String>> _pickFromProfile(List<_PickableDoc> available) async {
    if (available.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('No matching profile documents uploaded yet.'),
          backgroundColor: Colors.orange,
        ));
      }
      return [];
    }

    final chosen = await showModalBottomSheet<_PickableDoc>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _DocumentPickerSheet(docs: available),
    );
    if (chosen == null) return [];

    try {
      final cookie = AuthManager.getAuthCookie();
      final response = await http.get(
        Uri.parse(chosen.url),
        headers: {if (cookie != null) 'Cookie': cookie},
      );
      if (response.statusCode == 200) {
        final dir      = await getTemporaryDirectory();
        final safeName = chosen.originalName.replaceAll(RegExp(r'[^\w.\-]'), '_');
        final file     = File('${dir.path}/$safeName');
        await file.writeAsBytes(response.bodyBytes);
        final uri = Uri.file(file.path).toString();
        debugPrint('[WebView] profile doc URI: $uri');
        Future.delayed(const Duration(milliseconds: 300), () {
          if (mounted) _notifyFileInputChanged(null);
        });
        return [uri];
      }
      debugPrint('[WebView] profile download HTTP ${response.statusCode}');
    } catch (e) {
      debugPrint('[WebView] _pickFromProfile error: $e');
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Could not download document. Try again.'),
        backgroundColor: Colors.red,
      ));
    }
    return [];
  }

  // ── Desktop / mobile view toggle ─────────────────────────────────────────────

  Future<void> _toggleDesktopMode() async {
    final next = !_isDesktopMode;
    setState(() => _isDesktopMode = next);
    
    // Set user agent - use platform-specific controller on Android for better compatibility
    if (_controller.platform is AndroidWebViewController) {
      final androidController = _controller.platform as AndroidWebViewController;
      await androidController.setUserAgent(next ? _desktopUserAgent : null);
    } else {
      await _controller.setUserAgent(next ? _desktopUserAgent : null);
    }
    
    await _controller.reload();
  }

  /// Force a desktop-width viewport so the page renders like a desktop browser.
  void _injectDesktopViewport() {
    _controller.runJavaScript('''
      (function() {
        var existing = document.querySelector('meta[name="viewport"]');
        // Use a reasonable scale (0.5 = zoomed out to show desktop layout)
        var content  = 'width=1280, initial-scale=0.5, maximum-scale=5.0, user-scalable=yes';
        if (existing) {
          existing.setAttribute('content', content);
        } else {
          var meta    = document.createElement('meta');
          meta.name   = 'viewport';
          meta.content = content;
          document.head.appendChild(meta);
        }
        // Also set a min-width on body to prevent mobile-responsive shrinking
        if (!document.body.style.minWidth) {
          document.body.style.minWidth = '1280px';
        }
      })();
    ''');
  }

  void _injectAutofillScript() {
    debugPrint('Injecting autofill script');
    const script = '''
      (function() {
        // Wait for DOM + jQuery (if present) to be ready
        function waitForReady(callback) {
          if (document.readyState === 'complete' || document.readyState === 'interactive') {
            // DOM is ready, wait a bit more for jQuery/scripts to initialize
            if (typeof jQuery !== 'undefined') {
              jQuery(document).ready(callback);
            } else {
              setTimeout(callback, 500);
            }
          } else {
            document.addEventListener('DOMContentLoaded', function() {
              if (typeof jQuery !== 'undefined') {
                jQuery(document).ready(callback);
              } else {
                setTimeout(callback, 500);
              }
            });
          }
        }
        
        waitForReady(function() {
          // Remove existing autofill buttons if any
          document.querySelectorAll('.laksh-autofill-btn').forEach(btn => btn.remove());
        
        // Remove existing wrappers to reset state
        document.querySelectorAll('.laksh-autofill-wrapper').forEach(wrapper => {
          const input = wrapper.querySelector('input, textarea, select');
          if (input && input.parentElement === wrapper) {
            wrapper.parentElement.insertBefore(input, wrapper);
            wrapper.remove();
          }
        });
        
        // Reset processed inputs tracking
        if (window.lakshProcessedInputs) {
          window.lakshProcessedInputs = new WeakSet();
        }
        
        // Function to create magic button
        function createMagicButton(input) {
          // Skip if this specific input is already wrapped
          if (input.parentElement && input.parentElement.classList.contains('laksh-autofill-wrapper')) {
            return;
          }
          
          // Create button container
          const buttonContainer = document.createElement('div');
          buttonContainer.className = 'laksh-autofill-wrapper';
          buttonContainer.style.position = 'relative';
          buttonContainer.style.display = 'inline-block';
          buttonContainer.style.width = '100%';
          
          // Wrap input in container
          const parent = input.parentElement;
          parent.insertBefore(buttonContainer, input);
          buttonContainer.appendChild(input);
          
          // Create magic button
          const button = document.createElement('button');
          button.className = 'laksh-autofill-btn';
          // Use textContent instead of innerHTML to avoid TrustedHTML / CSP issues
          button.textContent = '✨';
          button.style.cssText = `
            position: absolute;
            right: 8px;
            top: 50%;
            transform: translateY(-50%);
            background: linear-gradient(135deg, #10b981 0%, #059669 100%);
            border: none;
            border-radius: 50%;
            width: 32px;
            height: 32px;
            cursor: pointer;
            display: flex;
            align-items: center;
            justify-content: center;
            font-size: 16px;
            z-index: 1000;
            box-shadow: 0 2px 8px rgba(16, 185, 129, 0.3);
            transition: all 0.2s ease;
          `;
          
          // Add padding to input to make room for button
          input.style.paddingRight = '45px';
          
          // Hover effect
          button.onmouseenter = function() {
            this.style.transform = 'translateY(-50%) scale(1.1)';
            this.style.boxShadow = '0 4px 12px rgba(16, 185, 129, 0.4)';
          };
          button.onmouseleave = function() {
            this.style.transform = 'translateY(-50%) scale(1)';
            this.style.boxShadow = '0 2px 8px rgba(16, 185, 129, 0.3)';
          };
          
          // For file inputs: just trigger the native chooser (intercepted by Flutter)
          if (input.type.toLowerCase() === 'file') {
            button.textContent = '📎';
            button.title = 'Pick from profile';
            button.onclick = function(e) {
              e.preventDefault();
              e.stopPropagation();
              input.click();
            };
            buttonContainer.appendChild(button);
            return;
          }

          // Click handler (text/select fields)
          button.onclick = function(e) {
            e.preventDefault();
            e.stopPropagation();
            
            // Show loading state
            const originalHtml = button.textContent;
            button.textContent = '⏳';
            button.style.pointerEvents = 'none';
            button.style.opacity = '0.7';
            
            // Store input reference for later retrieval
            if (!window.lakshInputMap) {
              window.lakshInputMap = {};
            }
            
            // Always use / create a data-laksh-id so the fill lookup is
            // DOM-based (survives React/Vue re-renders that replace the node).
            let inputId = input.getAttribute('data-laksh-id');
            if (!inputId) {
              // Prefer the element's own id/name, fall back to a random key
              inputId = input.id || input.name ||
                        ('laksh_input_' + Math.random().toString(36).substr(2, 9));
              input.setAttribute('data-laksh-id', inputId);
            }
            
            // Also store reference as a fallback
            window.lakshInputMap[inputId] = input;
            
            // Get field information
            const fieldInfo = {
              name: input.name || '',
              id: input.id || '',
              placeholder: input.placeholder || '',
              type: input.type || 'text',
              value: input.value || ''
            };
            
            // Extract select options if it's a select element
            let selectOptions = null;
            if (input.tagName === 'SELECT') {
              selectOptions = Array.from(input.options).map(opt => opt.value || opt.text);
            }
            
            // Send to Flutter
            AutofillChannel.postMessage(JSON.stringify({
              action: 'requestAutofill',
              fieldInfo: fieldInfo,
              inputId: inputId,
              selectOptions: selectOptions
            }));
            
            // Reset button after a delay (will be reset when value is filled)
            setTimeout(() => {
              if (button.textContent === '⏳') {
                button.textContent = originalHtml;
                button.style.pointerEvents = 'auto';
                button.style.opacity = '1';
              }
            }, 5000);
          };
          
          buttonContainer.appendChild(button);
        }
        
        // Function to fill input
        window.fillInput = function(inputId, value) {
          const input = document.getElementById(inputId) || 
                       document.querySelector('[name="' + inputId + '"]') ||
                       document.querySelectorAll('input, textarea, select')[parseInt(inputId) || 0];
          
          if (input) {
            input.value = value;
            input.dispatchEvent(new Event('input', { bubbles: true }));
            input.dispatchEvent(new Event('change', { bubbles: true }));
            
            // Trigger focus and blur to ensure validation
            input.focus();
            input.blur();
            
            return true;
          }
          return false;
        };
        
        // Check if field is OTP-related
        function isOtpField(input) {
          const name = (input.name || '').toLowerCase();
          const id = (input.id || '').toLowerCase();
          const placeholder = (input.placeholder || '').toLowerCase();
          const type = input.type.toLowerCase();
          
          // Check for OTP-related keywords
          const otpKeywords = ['otp', 'one-time', 'verification', 'code', 'pin'];
          const fieldText = name + ' ' + id + ' ' + placeholder;
          
          // Skip password fields that are likely OTP (6 digits, etc.)
          if (type === 'password' || type === 'tel') {
            if (otpKeywords.some(keyword => fieldText.includes(keyword))) {
              return true;
            }
            // Skip if maxLength is 6 or less (likely OTP)
            if (input.maxLength && input.maxLength <= 6) {
              return true;
            }
          }
          
          return false;
        }
        
        // Track processed inputs to avoid duplicates (use global to persist across re-injections)
        if (!window.lakshProcessedInputs) {
          window.lakshProcessedInputs = new WeakSet();
        }
        const processedInputs = window.lakshProcessedInputs;
        
        // Find all input fields - include inputs without explicit type (defaults to text)
        function attachAutofillButtons() {
          // Get all inputs including those without type attribute (which default to text)
          const allInputs = document.querySelectorAll('input, textarea, select');
          const inputs = Array.from(allInputs).filter(input => {
            // Include text inputs (default or explicit) + file inputs
            if (input.tagName === 'INPUT') {
              const type = input.type.toLowerCase();
              return type === 'text' || type === 'email' || type === 'tel' || 
                     type === 'number' || type === 'date' || type === 'password' ||
                     type === '' || type === 'search' || type === 'url' ||
                     type === 'file';
            }
            // Include textarea and select
            return input.tagName === 'TEXTAREA' || input.tagName === 'SELECT';
          });
          
          // console.log('[Laksh Autofill] Found ' + inputs.length + ' total inputs');
          
          
          inputs.forEach((input, index) => {
            
            // Skip if already processed
            if (processedInputs.has(input)) {
              return;
            }
            
            // Skip hidden inputs and buttons
            if (input.type === 'hidden' || input.type === 'button' || input.type === 'submit') {
              processedInputs.add(input);
              return;
            }
            
            // Skip if input is inside a button or link
            if (input.closest('button') || input.closest('a')) {
              processedInputs.add(input);
              return;
            }
            
            // Skip OTP fields
            if (isOtpField(input)) {
              processedInputs.add(input);
              return;
            }
            
            // Skip if this specific input is already wrapped in our container
            if (input.parentElement && input.parentElement.classList.contains('laksh-autofill-wrapper')) {
              processedInputs.add(input);
              return;
            }
            
            // Check if input is visible (be less strict - only skip if truly hidden)
            const style = window.getComputedStyle(input);
            const rect = input.getBoundingClientRect();
            const isVisible = style.display !== 'none' && 
                             style.visibility !== 'hidden' && 
                             style.opacity !== '0' &&
                             rect.width > 0 && 
                             rect.height > 0;
            
            if (!isVisible) {
              // Don't mark as processed — check again later when it becomes visible
              return;
            }
            
            createMagicButton(input);
            processedInputs.add(input);
          });
          
        }
        
        // Debounce function to avoid excessive calls
        let attachTimeout = null;
        function debouncedAttach() {
          if (attachTimeout) {
            clearTimeout(attachTimeout);
          }
          attachTimeout = setTimeout(() => {
            attachAutofillButtons();
          }, 100);
        }
        
        // Initial attachment
        attachAutofillButtons();
        
        // Watch for dynamically added inputs
        const observer = new MutationObserver(function(mutations) {
          let shouldAttach = false;
          const addedInputs = [];
          
          mutations.forEach(function(mutation) {
            // Check if any added nodes are inputs or contain inputs
            mutation.addedNodes.forEach(function(node) {
              if (node.nodeType === 1) { // Element node
                if (node.tagName === 'INPUT' || node.tagName === 'TEXTAREA' || node.tagName === 'SELECT') {
                  shouldAttach = true;
                  addedInputs.push({
                    tag: node.tagName,
                    type: node.type || 'N/A',
                    id: node.id || 'N/A',
                    name: node.name || 'N/A'
                  });
                } else if (node.querySelectorAll) {
                  const inputs = node.querySelectorAll('input, textarea, select');
                  if (inputs.length > 0) {
                    shouldAttach = true;
                    inputs.forEach(function(inp) {
                      addedInputs.push({
                        tag: inp.tagName,
                        type: inp.type || 'N/A',
                        id: inp.id || 'N/A',
                        name: inp.name || 'N/A'
                      });
                    });
                  }
                }
              }
            });
          });
          
          if (shouldAttach) {
            // console.log('[Laksh Autofill] MutationObserver detected new inputs:', addedInputs);
            debouncedAttach();
          }
        });
        
        observer.observe(document.body, {
          childList: true,
          subtree: true,
          attributes: false
        });
        
        // Also attach on form focus, change, and input events
        document.addEventListener('focusin', function(e) {
          if (e.target.tagName === 'INPUT' || e.target.tagName === 'TEXTAREA' || e.target.tagName === 'SELECT') {
            debouncedAttach();
          }
        }, true);
        
        // Watch for select/change events that might reveal new fields
        document.addEventListener('change', function(e) {
          if (e.target.tagName === 'SELECT' || e.target.tagName === 'INPUT') {
            debouncedAttach();
          }
        }, true);
        
        // Watch for input events that might trigger dynamic content
        document.addEventListener('input', function(e) {
          if (e.target.tagName === 'INPUT' || e.target.tagName === 'TEXTAREA') {
            debouncedAttach();
          }
        }, true);
        
        // Also check after a short delay to catch fields that appear after initial scripts
        setTimeout(function() {
          // console.log('[Laksh Autofill] Delayed check for fields');
          attachAutofillButtons();
        }, 500);
        
        setTimeout(function() {
          // console.log('[Laksh Autofill] Second delayed check for fields');
          attachAutofillButtons();
        }, 1500);
        
        // Listen for click events that might reveal fields
        document.addEventListener('click', function(e) {
          setTimeout(function() {
            debouncedAttach();
          }, 300);
        }, true);
        }); // End waitForReady callback
      })();
    ''';
    
    _controller.runJavaScript(script);
  }

  Future<void> _handleAutofillRequest(String message) async {
    try {
      // Parse JSON message
      final data = jsonDecode(message) as Map<String, dynamic>;
      
      // Extract field info
      final fieldInfo = data['fieldInfo'] as Map<String, dynamic>? ?? {};
      final inputId = data['inputId'] as String? ?? '';
      final selectOptionsData = data['selectOptions'];
      List<String>? selectOptions;
      
      if (selectOptionsData != null && selectOptionsData is List) {
        selectOptions = selectOptionsData.map((e) => e.toString()).toList();
      }
      
      final fieldName = fieldInfo['name'] as String? ?? '';
      final fieldId = fieldInfo['id'] as String? ?? '';
      final placeholder = fieldInfo['placeholder'] as String? ?? '';
      final fieldType = fieldInfo['type'] as String? ?? '';
      
      // Determine field label for display – prefer placeholder (what user actually sees)
      String fieldLabel = placeholder.isNotEmpty
          ? placeholder
          : (fieldName.isNotEmpty
              ? fieldName
              : (fieldId.isNotEmpty ? fieldId : 'Field'));
      
      // Check if we have cached suggestions for this field
      List<String> cachedSuggestions = _cachedSuggestions[inputId] ?? [];
      
      // If no cached suggestions, automatically fetch once before showing dialog
      if (cachedSuggestions.isEmpty) {
        // Fetch suggestions automatically (this is fast, user won't notice delay)
        final fetchedSuggestions = await AutofillService.getSuggestions(
          fieldName: fieldName,
          fieldId: fieldId,
          placeholder: placeholder,
          fieldType: fieldType,
          selectOptions: selectOptions,
        );
        
        // Update cache
        setState(() {
          _cachedSuggestions[inputId] = fetchedSuggestions;
        });
        
        // Use fetched suggestions
        cachedSuggestions = fetchedSuggestions;
      }
      
      // Show dialog with cached/fetched suggestions
      final selectedValue = await AutofillDialog.show(
        context,
        suggestions: cachedSuggestions,
        fieldLabel: fieldLabel,
        isLoading: false,
        onRefetch: () async {
          // Refetch suggestions for this specific field
          final newSuggestions = await AutofillService.getSuggestions(
            fieldName: fieldName,
            fieldId: fieldId,
            placeholder: placeholder,
            fieldType: fieldType,
            selectOptions: selectOptions,
          );
          
          // Update cache
          setState(() {
            _cachedSuggestions[inputId] = newSuggestions;
          });
          
          return newSuggestions;
        },
      );
      
      if (selectedValue != null && selectedValue.isNotEmpty) {
        // Fill the input field
        await _fillInput(inputId, selectedValue);
      }
      
      // Reset button state
      await _resetButtonState(inputId);
    } catch (e) {
      print('Error handling autofill request: $e');
      print('Message received: $message');
    }
  }

  Future<void> _fillInput(String inputId, String value) async {
    final escapedValue = jsonEncode(value);
    final escapedId   = jsonEncode(inputId);

    final script = '''
      (function() {
        var id    = $escapedId;
        var value = $escapedValue;

        // ── 1. Resolve the input element ────────────────────────────────────
        // Prefer live DOM lookups over the stored reference because
        // React / Vue re-renders detach the old element from the DOM.
        var input = null;

        // a) data-laksh-id attribute (most reliable for generated IDs)
        input = document.querySelector('[data-laksh-id="' + id + '"]');

        // b) element id
        if (!input) input = document.getElementById(id);

        // c) name attribute
        if (!input) input = document.querySelector('[name="' + id + '"]');

        // d) stored map reference — only use if still attached to the DOM
        if (!input && window.lakshInputMap && window.lakshInputMap[id]) {
          var ref = window.lakshInputMap[id];
          if (document.contains(ref)) input = ref;
        }

        if (!input) return false;

        // ── 2. Focus first (some frameworks ignore events on unfocused fields)
        input.focus();

        // ── 3. SELECT element — match by value or visible text ──────────────
        if (input.tagName === 'SELECT') {
          var opts = Array.from(input.options);
          var match =
            opts.find(function(o){ return o.value === value; }) ||
            opts.find(function(o){ return o.text  === value; }) ||
            opts.find(function(o){ return o.value.toLowerCase() === value.toLowerCase(); }) ||
            opts.find(function(o){ return o.text.toLowerCase()  === value.toLowerCase(); }) ||
            opts.find(function(o){ return o.text.toLowerCase().includes(value.toLowerCase()); });
          if (match) {
            input.value = match.value;
            input.dispatchEvent(new Event('change', { bubbles: true, cancelable: true }));
            input.dispatchEvent(new Event('input',  { bubbles: true, cancelable: true }));
          }
          input.blur();
          return !!match;
        }

        // ── 4. TEXT / TEXTAREA — use native prototype setter (React-safe) ───
        // React stores its own lastValue on the fiber and compares it with the
        // DOM node's value via the *prototype* setter, not the instance property.
        // Setting input.value directly writes to the instance property which React
        // already overrode — so React sees "no change" and discards our value
        // on the next render.  The prototype setter bypasses that.
        try {
          var proto = (input.tagName === 'TEXTAREA')
            ? window.HTMLTextAreaElement.prototype
            : window.HTMLInputElement.prototype;
          var nativeSetter = Object.getOwnPropertyDescriptor(proto, 'value') &&
                             Object.getOwnPropertyDescriptor(proto, 'value').set;
          if (nativeSetter) {
            nativeSetter.call(input, value);
          } else {
            input.value = value;
          }
        } catch(e) {
          input.value = value;
        }

        // ── 5. Fire events in the order browsers naturally produce them ──────
        input.dispatchEvent(new KeyboardEvent('keydown',  { bubbles: true, cancelable: true }));
        input.dispatchEvent(new KeyboardEvent('keypress', { bubbles: true, cancelable: true }));
        input.dispatchEvent(new Event        ('input',    { bubbles: true, cancelable: true }));
        input.dispatchEvent(new KeyboardEvent('keyup',    { bubbles: true, cancelable: true }));
        input.dispatchEvent(new Event        ('change',   { bubbles: true, cancelable: true }));

        // ── 6. Blur after a tick so validation / onBlur handlers fire ────────
        setTimeout(function() {
          input.dispatchEvent(new Event('blur', { bubbles: true }));
          input.blur();
        }, 80);

        return true;
      })();
    ''';

    await _controller.runJavaScript(script);
  }

  Future<void> _resetButtonState(String inputId) async {
    final script = '''
      (function() {
        const input = window.lakshInputMap && window.lakshInputMap['$inputId'];
        if (input && input.parentElement) {
          const btn = input.parentElement.querySelector('.laksh-autofill-btn');
          if (btn) {
            btn.textContent = '✨';
            btn.style.pointerEvents = 'auto';
            btn.style.opacity = '1';
          }
        }
      })();
    ''';
    await _controller.runJavaScript(script);
  }

  Future<void> _handleAutoFillAll() async {
    setState(() {
      _isAutoFillingAll = true;
    });

    try {
      // Use a JavaScript channel to get fields data
      _fieldsCompleter = Completer<String>();
      
      // Collect all form fields from the page (use same logic as attachAutofillButtons)
      final fieldsScript = '''
        (function() {
          // Get all inputs including those without type attribute (which default to text)
          const allInputs = document.querySelectorAll('input, textarea, select');
          const inputs = Array.from(allInputs).filter(input => {
            // Include text inputs (default or explicit)
            if (input.tagName === 'INPUT') {
              const type = input.type.toLowerCase();
              return type === 'text' || type === 'email' || type === 'tel' || 
                     type === 'number' || type === 'date' || type === 'password' ||
                     type === '' || type === 'search' || type === 'url';
            }
            // Include textarea and select
            return input.tagName === 'TEXTAREA' || input.tagName === 'SELECT';
          });
          
          console.log('[Laksh Fill All] Found ' + inputs.length + ' total inputs');
          
          const fields = [];
          
          // Check if field is OTP-related (same logic as attachAutofillButtons)
          function isOtpField(input) {
            const name = (input.name || '').toLowerCase();
            const id = (input.id || '').toLowerCase();
            const placeholder = (input.placeholder || '').toLowerCase();
            const type = input.type.toLowerCase();
            
            const otpKeywords = ['otp', 'one-time', 'verification', 'code', 'pin'];
            const fieldText = name + ' ' + id + ' ' + placeholder;
            
            if (type === 'password' || type === 'tel') {
              if (otpKeywords.some(keyword => fieldText.includes(keyword))) {
                return true;
              }
              if (input.maxLength && input.maxLength <= 6) {
                return true;
              }
            }
            
            return false;
          }
          
          inputs.forEach((input, index) => {
            // Skip hidden inputs and buttons
            if (input.type === 'hidden' || input.type === 'button' || input.type === 'submit') {
              console.log('[Laksh Fill All] Skipping input #' + index + ' (hidden/button):', {
                type: input.type,
                id: input.id || 'N/A',
                name: input.name || 'N/A'
              });
              return;
            }
            
            // Skip if input is inside a button or link
            if (input.closest('button') || input.closest('a')) {
              console.log('[Laksh Fill All] Skipping input #' + index + ' (inside button/link)');
              return;
            }
            
            // Skip OTP fields
            if (isOtpField(input)) {
              console.log('[Laksh Fill All] Skipping input #' + index + ' (OTP field)');
              return;
            }
            
            // Check visibility (same as attachAutofillButtons)
            const style = window.getComputedStyle(input);
            const rect = input.getBoundingClientRect();
            const isVisible = style.display !== 'none' && 
                             style.visibility !== 'hidden' && 
                             style.opacity !== '0' &&
                             rect.width > 0 && 
                             rect.height > 0;
            
            if (!isVisible) {
              console.log('[Laksh Fill All] Skipping input #' + index + ' (invisible):', {
                display: style.display,
                visibility: style.visibility,
                width: rect.width,
                height: rect.height
              });
              return;
            }
            
            // Generate ID if needed
            let inputId = input.id || input.name;
            if (!inputId) {
              inputId = 'laksh_input_' + Math.random().toString(36).substr(2, 9);
              input.setAttribute('data-laksh-id', inputId);
            }
            
            // Store in map
            if (!window.lakshInputMap) {
              window.lakshInputMap = {};
            }
            window.lakshInputMap[inputId] = input;
            
            // Extract select options
            let selectOptions = null;
            if (input.tagName === 'SELECT') {
              selectOptions = Array.from(input.options).map(opt => opt.value || opt.text);
            }
            
            const fieldData = {
              inputId: inputId,
              fieldInfo: {
                name: input.name || '',
                id: input.id || '',
                placeholder: input.placeholder || '',
                type: input.type || 'text',
              },
              selectOptions: selectOptions
            };
            
            console.log('[Laksh Fill All] Including input #' + index + ':', fieldData);
            fields.push(fieldData);
          });
          
          console.log('[Laksh Fill All] Total fields collected:', fields.length);
          FieldsChannel.postMessage(JSON.stringify(fields));
        })();
      ''';

      _controller.runJavaScript(fieldsScript);
      
      // Wait for response with timeout
      final fieldsJson = await _fieldsCompleter!.future.timeout(
        const Duration(seconds: 5),
        onTimeout: () => '',
      );
      
      if (fieldsJson.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No fillable fields found'),
              backgroundColor: Colors.orange,
            ),
          );
        }
        return;
      }

      final fieldsData = jsonDecode(fieldsJson) as List<dynamic>;
      
      if (fieldsData.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No fillable fields found'),
              backgroundColor: Colors.orange,
            ),
          );
        }
        return;
      }

      // Call bulk autofill API
      final bulkSuggestions = await _getBulkAutofillSuggestions(fieldsData);
      
      if (bulkSuggestions.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No suggestions available'),
              backgroundColor: Colors.orange,
            ),
          );
        }
        return;
      }

      // Store suggestions in memory (don't auto-fill)
      setState(() {
        _cachedSuggestions = bulkSuggestions;
      });

      // Count fields with suggestions
      int fieldsWithSuggestions = bulkSuggestions.values
          .where((suggestions) => suggestions.isNotEmpty)
          .length;

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Loaded suggestions for $fieldsWithSuggestions field${fieldsWithSuggestions != 1 ? 's' : ''}. Click magic buttons to fill.'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      print('Error in auto fill all: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isAutoFillingAll = false;
        });
      }
    }
  }

  Future<Map<String, List<String>>> _getBulkAutofillSuggestions(List<dynamic> fields) async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/api/ai/autofill-bulk');
      final cookie = AuthManager.getAuthCookie();
      
      final requestBody = {
        'fields': fields,
      };

      final response = await http.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
          if (cookie != null) 'Cookie': cookie,
        },
        body: json.encode(requestBody),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true && data['data'] != null) {
          final suggestions = data['data']['suggestions'] as Map<String, dynamic>?;
          if (suggestions != null) {
            return suggestions.map((key, value) {
              if (value is List) {
                return MapEntry(key, value.map((v) => v.toString()).where((v) => v.isNotEmpty && v != 'null').toList());
              } else if (value != null && value.toString().isNotEmpty && value.toString() != 'null') {
                return MapEntry(key, [value.toString()]);
              } else {
                return MapEntry(key, <String>[]);
              }
            });
          }
        }
      }
      return {};
    } catch (e) {
      print('Error getting bulk autofill suggestions: $e');
      return {};
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.title,
          style: const TextStyle(fontSize: 16),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => _controller.reload(),
          ),
          // Desktop / Mobile view toggle
          Tooltip(
            message: _isDesktopMode ? 'Switch to Mobile View' : 'Switch to Desktop View',
            child: IconButton(
              icon: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                transitionBuilder: (child, anim) =>
                    ScaleTransition(scale: anim, child: child),
                child: Icon(
                  _isDesktopMode
                      ? Icons.phone_android_rounded
                      : Icons.desktop_windows_rounded,
                  key: ValueKey(_isDesktopMode),
                ),
              ),
              onPressed: _toggleDesktopMode,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.auto_awesome),
            tooltip: 'Re-inject autofill buttons',
            onPressed: () => _injectAutofillScript(),
          ),
          TextButton.icon(
            icon: _isAutoFillingAll
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : const Icon(Icons.auto_fix_high, size: 18),
            label: Text(
              _isAutoFillingAll ? 'Filling...' : 'Fill All',
              style: const TextStyle(fontSize: 12),
            ),
            onPressed: _isAutoFillingAll ? null : _handleAutoFillAll,
            style: TextButton.styleFrom(
              foregroundColor: Colors.black,
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_isLoading)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: LinearProgressIndicator(
                value: _loadingProgress,
                backgroundColor: Colors.grey.shade200,
                valueColor: AlwaysStoppedAnimation<Color>(Colors.green.shade600),
              ),
            ),
        ],
      ),
    );
  }
}

// ─── File source enum ─────────────────────────────────────────────────────────

enum _FileSource { device, profile }

// ─── Source picker bottom sheet ───────────────────────────────────────────────

class _FileSourceSheet extends StatelessWidget {
  final int profileDocCount;
  final List<String> accepts;

  const _FileSourceSheet({
    required this.profileDocCount,
    required this.accepts,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).padding.bottom + 20,
        left: 20,
        right: 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Container(
            margin: const EdgeInsets.symmetric(vertical: 14),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          // Header
          Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.green.shade400, Colors.green.shade700],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.attach_file_rounded,
                      color: Colors.white, size: 28),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Choose File Source',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  'Where would you like to pick the file from?',
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade500),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          // Option 1 — Device
          _SourceOptionTile(
            icon: Icons.smartphone_rounded,
            iconBg: const Color(0xFFE8F5E9),
            iconColor: const Color(0xFF2E7D32),
            title: 'Select from Device',
            subtitle: 'Browse files stored on your phone',
            onTap: () => Navigator.of(context).pop(_FileSource.device),
          ),
          const SizedBox(height: 12),
          // Option 2 — Profile
          _SourceOptionTile(
            icon: Icons.person_rounded,
            iconBg: const Color(0xFFE3F2FD),
            iconColor: const Color(0xFF1565C0),
            title: 'Select from Profile',
            subtitle: profileDocCount > 0
                ? '$profileDocCount document${profileDocCount == 1 ? '' : 's'} available'
                : 'No matching documents uploaded yet',
            badge: profileDocCount > 0 ? '$profileDocCount' : null,
            disabled: profileDocCount == 0,
            onTap: profileDocCount > 0
                ? () => Navigator.of(context).pop(_FileSource.profile)
                : null,
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _SourceOptionTile extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final String? badge;
  final bool disabled;
  final VoidCallback? onTap;

  const _SourceOptionTile({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    this.badge,
    this.disabled = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: disabled ? 0.45 : 1.0,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: disabled ? Colors.grey.shade200 : Colors.grey.shade200,
                width: 1.5,
              ),
              color: disabled ? Colors.grey.shade50 : Colors.white,
              boxShadow: disabled
                  ? null
                  : [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      )
                    ],
            ),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: iconColor, size: 26),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: disabled
                              ? Colors.grey.shade400
                              : Colors.grey.shade900,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 12,
                          color: disabled
                              ? Colors.grey.shade400
                              : Colors.grey.shade500,
                        ),
                      ),
                    ],
                  ),
                ),
                if (badge != null) ...[
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: iconBg,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      badge!,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: iconColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                if (!disabled)
                  Icon(Icons.arrow_forward_ios_rounded,
                      size: 15, color: Colors.grey.shade400),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Data model for a pickable document ──────────────────────────────────────

class _PickableDoc {
  final String field;
  final String label;
  final IconData icon;
  final bool isImage;
  final String url;
  final String originalName;

  const _PickableDoc({
    required this.field,
    required this.label,
    required this.icon,
    required this.isImage,
    required this.url,
    required this.originalName,
  });
}

// ─── Document picker bottom sheet ─────────────────────────────────────────────

class _DocumentPickerSheet extends StatelessWidget {
  final List<_PickableDoc> docs;
  const _DocumentPickerSheet({required this.docs});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).padding.bottom + 12,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle bar
          Container(
            margin: const EdgeInsets.symmetric(vertical: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          // Title
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.folder_open_rounded,
                      color: Colors.green.shade700, size: 20),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Pick from Profile',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w700)),
                      SizedBox(height: 2),
                      Text('Select a document to attach to this form',
                          style:
                              TextStyle(fontSize: 12, color: Colors.grey)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          // Document list
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.55,
            ),
            child: ListView.separated(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
              itemCount: docs.length,
              separatorBuilder: (_, __) => const SizedBox(height: 4),
              itemBuilder: (ctx, i) {
                final doc = docs[i];
                return Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => Navigator.of(ctx).pop(doc),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade100),
                        color: Colors.grey.shade50,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: Colors.green.shade50,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(doc.icon,
                                color: Colors.green.shade700, size: 22),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(doc.label,
                                    style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600)),
                                const SizedBox(height: 2),
                                Text(
                                  doc.originalName,
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade500),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: doc.isImage
                                  ? Colors.orange.shade50
                                  : Colors.red.shade50,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              doc.isImage ? 'JPEG' : 'PDF',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: doc.isImage
                                    ? Colors.orange.shade700
                                    : Colors.red.shade700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(Icons.arrow_forward_ios_rounded,
                              size: 14, color: Colors.grey.shade400),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
