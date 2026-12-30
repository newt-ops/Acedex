package com.aymen.acedex.pdf

import android.annotation.SuppressLint
import android.content.Context
import android.os.Handler
import android.os.Looper
import android.print.PrintAttributes
import android.print.PrintManager
import android.webkit.JavascriptInterface
import android.webkit.WebResourceRequest
import android.webkit.WebView
import android.webkit.WebViewClient
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * Renders self-contained print-ready HTML booklets (with bundled offline KaTeX
 * math fonts and dark transparent Acedex logo) to A4 PDF via Android's native
 * PrintManager — zero extra Flutter plugins, zero server RAM cost, works offline.
 */
object MockExamPdfPlugin {
    private const val CHANNEL = "com.aymen.acedex/mock_exam_pdf"

    // Hold strong reference while printing so WebView isn't GC'd before spooling
    private var activeWebView: WebView? = null

    fun register(context: Context, messenger: BinaryMessenger) {
        MethodChannel(messenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "printHtmlToPdf" -> {
                    val html = call.argument<String>("html")
                    val jobName = call.argument<String>("jobName") ?: "Acedex Mock Exam"
                    if (html.isNullOrBlank()) {
                        result.error("INVALID_HTML", "HTML content is empty", null)
                        return@setMethodCallHandler
                    }
                    Handler(Looper.getMainLooper()).post {
                        renderAndPrint(context, html, jobName, result)
                    }
                }

                else -> result.notImplemented()
            }
        }
    }

    @SuppressLint("SetJavaScriptEnabled", "AddJavascriptInterface")
    private fun renderAndPrint(
        activityContext: Context,
        html: String,
        jobName: String,
        result: MethodChannel.Result
    ) {
        try {
            val webView = WebView(activityContext)
            activeWebView = webView
            var dispatched = false
            val mainHandler = Handler(Looper.getMainLooper())

            fun triggerPrint() {
                if (dispatched) return
                dispatched = true
                try {
                    val printManager =
                        activityContext.getSystemService(Context.PRINT_SERVICE) as? PrintManager
                    if (printManager == null) {
                        result.error("PRINT_UNAVAILABLE", "Print service unavailable", null)
                        return
                    }
                    val adapter = webView.createPrintDocumentAdapter(jobName)
                    val attributes = PrintAttributes.Builder()
                        .setMediaSize(PrintAttributes.MediaSize.ISO_A4)
                        .setResolution(PrintAttributes.Resolution("pdf", "pdf", 300, 300))
                        .setMinMargins(PrintAttributes.Margins.NO_MARGINS)
                        .setColorMode(PrintAttributes.COLOR_MODE_MONOCHROME)
                        .build()
                    printManager.print(jobName, adapter, attributes)
                    result.success(true)
                } catch (e: Exception) {
                    result.error("PRINT_FAILED", e.message, null)
                }
            }

            webView.settings.apply {
                javaScriptEnabled = true
                allowFileAccess = true
                allowContentAccess = true
                loadWithOverviewMode = true
                useWideViewPort = true
            }

            webView.addJavascriptInterface(
                object {
                    @JavascriptInterface
                    fun onReady() {
                        mainHandler.postDelayed({ triggerPrint() }, 180L)
                    }
                },
                "AcedexPdf"
            )

            webView.webViewClient = object : WebViewClient() {
                override fun shouldOverrideUrlLoading(
                    view: WebView?,
                    request: WebResourceRequest?
                ): Boolean = false

                override fun onPageFinished(view: WebView?, url: String?) {
                    // Safety fallback if JS callback hasn't fired (e.g. exam with no LaTeX)
                    mainHandler.postDelayed({ triggerPrint() }, 900L)
                }
            }

            // Base URL enables loading bundled KaTeX & logo from flutter_assets cleanly offline
            webView.loadDataWithBaseURL(
                "file:///android_asset/flutter_assets/",
                html,
                "text/html",
                "UTF-8",
                null
            )
        } catch (e: Exception) {
            result.error("WEBVIEW_ERROR", e.message, null)
        }
    }
}
