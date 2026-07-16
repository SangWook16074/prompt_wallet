package dev.hansw.promptWallet.android.keyboard

import android.content.res.Configuration
import android.graphics.Color
import android.graphics.drawable.GradientDrawable
import android.graphics.drawable.RippleDrawable
import android.inputmethodservice.InputMethodService
import android.os.Handler
import android.os.Looper
import android.text.Editable
import android.text.InputType
import android.text.TextWatcher
import android.util.TypedValue
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.ViewGroup
import android.widget.EditText
import android.widget.FrameLayout
import android.widget.HorizontalScrollView
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import dev.hansw.promptWallet.android.R

/** Gboard 정확 매칭 monochrome 팔레트. */
private data class Palette(
    val bg: Int,             // 키보드 chrome 배경 (Gboard 배경과 동일)
    val surface: Int,        // 카드/키 표면 (Gboard 문자키)
    val surfaceCommand: Int, // 보조키 (Backspace 등 Gboard 어두운 키)
    val surfaceVariant: Int, // 검색바, 메타 칩 배경
    val surfaceContainer: Int, // 하단 바
    val outline: Int,
    val outlineVariant: Int,
    val textPrimary: Int,
    val textSecondary: Int,
    val textMuted: Int,
    val accent: Int,
    val onAccent: Int,
    val rippleHighlight: Int,
) {
    companion object {
        // Pixel Gboard 다크 — 배경 #202124 / 문자키 #3C4043
        val dark = Palette(
            bg = Color.parseColor("#202124"),
            surface = Color.parseColor("#3C4043"),
            surfaceCommand = Color.parseColor("#2D2F31"),
            surfaceVariant = Color.parseColor("#2D2F31"),
            surfaceContainer = Color.parseColor("#1A1B1D"),
            outline = Color.parseColor("#5F6368"),
            outlineVariant = Color.parseColor("#3C4043"),
            textPrimary = Color.parseColor("#E8EAED"),
            textSecondary = Color.parseColor("#BDC1C6"),
            textMuted = Color.parseColor("#80868B"),
            accent = Color.parseColor("#E8EAED"),
            onAccent = Color.parseColor("#202124"),
            rippleHighlight = Color.parseColor("#33FFFFFF"),
        )
        // Pixel Gboard 라이트 — 배경 #DDE1E5 / 문자키 #FFFFFF
        val light = Palette(
            bg = Color.parseColor("#DEE1E5"),
            surface = Color.parseColor("#FFFFFF"),
            surfaceCommand = Color.parseColor("#ABAFBA"),
            surfaceVariant = Color.parseColor("#E8EAED"),
            surfaceContainer = Color.parseColor("#D2D6DB"),
            outline = Color.parseColor("#BDC1C6"),
            outlineVariant = Color.parseColor("#DADCE0"),
            textPrimary = Color.parseColor("#202124"),
            textSecondary = Color.parseColor("#5F6368"),
            textMuted = Color.parseColor("#9AA0A6"),
            accent = Color.parseColor("#202124"),
            onAccent = Color.parseColor("#FFFFFF"),
            rippleHighlight = Color.parseColor("#1F000000"),
        )
    }
}

/**
 * Prompt Wallet — Android Custom IME (Material 3 룩).
 *
 * PRD §2.3 A의 Android 등가물. 키보드 위에서 저장된 프롬프트를 1탭으로 호스트 앱
 * 입력창에 삽입한다. 데이터는 메인 앱이 갱신하는 snapshot.json을 read-only로 읽음.
 *
 * UI 디자인: Material 3 / Gboard 톤. SearchBar 캡슐, FilterChip 탭(outlined/filled),
 * 12dp 카드 라운드, vector icon, ripple feedback.
 *
 * 변수가 있는 카드는 IME 내부에서 채우기 패널로 전환 (다이얼로그는 IME 위에 안 뜸).
 */
class PromptWalletInputMethodService : InputMethodService() {

    private lateinit var store: SnapshotStore
    private var selectedTab: Tab = Tab.Favorites
    private var pal: Palette = Palette.dark

    private fun refreshPalette() {
        val night = (resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK) ==
            Configuration.UI_MODE_NIGHT_YES
        pal = if (night) Palette.dark else Palette.light
    }

    // List mode views
    private lateinit var listModeContainer: LinearLayout
    private lateinit var listContainer: LinearLayout
    private lateinit var tabContainer: LinearLayout
    private lateinit var emptyView: TextView

    // Fill mode views
    private lateinit var fillModeContainer: LinearLayout
    private lateinit var fillHeader: TextView
    private lateinit var fillFieldsContainer: LinearLayout
    private var currentFillPrompt: SnapshotPrompt? = null
    private val fillValues: MutableMap<String, String> = mutableMapOf()

    override fun onCreate() {
        super.onCreate()
        store = SnapshotStore(applicationContext)
    }

    override fun onCreateInputView(): View {
        refreshPalette()
        store.reload()
        return buildKeyboardView()
    }

    override fun onStartInputView(info: android.view.inputmethod.EditorInfo?, restarting: Boolean) {
        super.onStartInputView(info, restarting)
        refreshPalette()
        store.reload()
        renderTabs()
        renderList()
        showListMode()
    }

    override fun onConfigurationChanged(newConfig: Configuration) {
        super.onConfigurationChanged(newConfig)
        refreshPalette()
        setInputView(buildKeyboardView())
    }

    // MARK: - Root structure

    private fun buildKeyboardView(): View {
        val ctx = this
        val root = LinearLayout(ctx).apply {
            orientation = LinearLayout.VERTICAL
            setBackgroundColor(pal.bg)
            layoutParams = ViewGroup.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                dp(400) // 시스템 키보드 대비 카드 리스트 충분히 보이도록 ↑
            )
        }

        val modeSwitcher = FrameLayout(ctx).apply {
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT
            )
        }
        listModeContainer = buildListMode()
        fillModeContainer = buildFillMode().apply { visibility = View.GONE }
        modeSwitcher.addView(listModeContainer)
        modeSwitcher.addView(fillModeContainer)
        root.addView(modeSwitcher)

        renderTabs()
        renderList()
        return root
    }

    // MARK: - List mode

    private fun buildListMode(): LinearLayout {
        val ctx = this
        val container = LinearLayout(ctx).apply {
            orientation = LinearLayout.VERTICAL
            layoutParams = FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT
            )
        }

        // 헤더 행 — 탭 (scrollable) + 우측 끝 백스페이스 키. 시스템 키보드 키 높이(44dp)에 맞춤.
        val headerRow = LinearLayout(ctx).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            val lp = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                dp(56)
            ).apply { setMargins(0, dp(6), 0, dp(2)) }
            layoutParams = lp
        }
        val tabsScroll = HorizontalScrollView(ctx).apply {
            isHorizontalScrollBarEnabled = false
            layoutParams = LinearLayout.LayoutParams(
                0, ViewGroup.LayoutParams.MATCH_PARENT, 1f
            )
        }
        tabContainer = LinearLayout(ctx).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setPadding(dp(12), 0, dp(8), 0)
            layoutParams = ViewGroup.LayoutParams(
                ViewGroup.LayoutParams.WRAP_CONTENT,
                ViewGroup.LayoutParams.MATCH_PARENT
            )
        }
        tabsScroll.addView(tabContainer)
        headerRow.addView(tabsScroll)
        headerRow.addView(buildBackspaceButton().apply {
            layoutParams = LinearLayout.LayoutParams(dp(60), dp(44)).apply {
                setMargins(0, 0, dp(10), 0)
            }
        })
        container.addView(headerRow)

        // 리스트 — 키보드 전체 (헤더 아래부터 끝까지)
        val listScroll = ScrollView(ctx).apply {
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f
            )
            isVerticalScrollBarEnabled = false
        }
        listContainer = LinearLayout(ctx).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(12), dp(4), dp(12), dp(12))
        }
        emptyView = TextView(ctx).apply {
            text = "프롬프트 지갑에 저장된 프롬프트가 없습니다"
            setTextColor(pal.textMuted)
            textSize = 13f
            gravity = Gravity.CENTER
            visibility = View.GONE
            setPadding(0, dp(40), 0, dp(40))
        }
        listContainer.addView(emptyView)
        listScroll.addView(listContainer)
        container.addView(listScroll)

        return container
    }

    // MARK: - Fill mode

    private fun buildFillMode(): LinearLayout {
        val ctx = this
        val container = LinearLayout(ctx).apply {
            orientation = LinearLayout.VERTICAL
            layoutParams = FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT
            )
        }

        // M3 Top app bar 스타일 헤더
        val headerRow = LinearLayout(ctx).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setPadding(dp(16), dp(12), dp(8), dp(12))
            val lp = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT
            )
            layoutParams = lp
        }
        fillHeader = TextView(ctx).apply {
            setTextColor(pal.textPrimary)
            textSize = 16f
            setTypeface(typeface, android.graphics.Typeface.BOLD)
            maxLines = 1
            ellipsize = android.text.TextUtils.TruncateAt.END
            layoutParams = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f)
        }
        headerRow.addView(fillHeader)
        val cancelBtn = ImageView(ctx).apply {
            setImageResource(R.drawable.ic_close)
            imageTintList = android.content.res.ColorStateList.valueOf(pal.textSecondary)
            background = circularRipple(pal.rippleHighlight)
            setPadding(dp(8), dp(8), dp(8), dp(8))
            layoutParams = LinearLayout.LayoutParams(dp(40), dp(40))
            setOnClickListener { showListMode() }
        }
        headerRow.addView(cancelBtn)
        container.addView(headerRow)

        // M3 thin divider
        container.addView(View(ctx).apply {
            setBackgroundColor(pal.outlineVariant)
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, dp(1)
            )
        })

        val fieldsScroll = ScrollView(ctx).apply {
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f
            )
            isVerticalScrollBarEnabled = false
        }
        fillFieldsContainer = LinearLayout(ctx).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(16), dp(12), dp(16), dp(12))
        }
        fieldsScroll.addView(fillFieldsContainer)
        container.addView(fieldsScroll)

        // M3 Filled button — 완전 캡슐
        val insertBtn = TextView(ctx).apply {
            text = "삽입"
            setTextColor(pal.onAccent)
            textSize = 15f
            setTypeface(typeface, android.graphics.Typeface.BOLD)
            gravity = Gravity.CENTER
            background = rippleOver(rounded(pal.accent, dp(20)), pal.rippleHighlight)
            setPadding(dp(20), dp(12), dp(20), dp(12))
            val lp = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT
            ).apply { setMargins(dp(16), dp(8), dp(16), dp(12)) }
            layoutParams = lp
            setOnClickListener { commitFilledPrompt() }
        }
        container.addView(insertBtn)

        return container
    }

    private fun showFillMode(prompt: SnapshotPrompt) {
        currentFillPrompt = prompt
        fillValues.clear()
        prompt.variables.forEach { v ->
            fillValues[v] = prompt.variableDefaults[v] ?: ""
        }
        fillHeader.text = prompt.displayTitle
        renderFillFields(prompt)
        listModeContainer.visibility = View.GONE
        fillModeContainer.visibility = View.VISIBLE
    }

    private fun showListMode() {
        currentFillPrompt = null
        fillValues.clear()
        listModeContainer.visibility = View.VISIBLE
        fillModeContainer.visibility = View.GONE
    }

    private fun renderFillFields(prompt: SnapshotPrompt) {
        fillFieldsContainer.removeAllViews()
        val ctx = this
        prompt.variables.forEach { name ->
            val label = TextView(ctx).apply {
                text = "{{$name}}"
                setTextColor(pal.textSecondary)
                textSize = 12f
                setTypeface(typeface, android.graphics.Typeface.BOLD)
                val lp = LinearLayout.LayoutParams(
                    ViewGroup.LayoutParams.MATCH_PARENT,
                    ViewGroup.LayoutParams.WRAP_CONTENT
                ).apply { setMargins(0, dp(10), 0, dp(6)) }
                layoutParams = lp
            }
            fillFieldsContainer.addView(label)

            // M3 Outlined text field — outlineVariant border + transparent fill
            val input = EditText(ctx).apply {
                setText(fillValues[name] ?: "")
                hint = prompt.variableDefaults[name] ?: "값"
                setHintTextColor(pal.textMuted)
                setTextColor(pal.textPrimary)
                inputType = InputType.TYPE_CLASS_TEXT
                textSize = 15f
                background = roundedStroke(pal.surface, pal.outlineVariant, dp(8))
                setPadding(dp(14), dp(12), dp(14), dp(12))
                layoutParams = LinearLayout.LayoutParams(
                    ViewGroup.LayoutParams.MATCH_PARENT,
                    ViewGroup.LayoutParams.WRAP_CONTENT
                )
                addTextChangedListener(object : TextWatcher {
                    override fun beforeTextChanged(s: CharSequence?, start: Int, count: Int, after: Int) {}
                    override fun onTextChanged(s: CharSequence?, start: Int, before: Int, count: Int) {}
                    override fun afterTextChanged(s: Editable?) {
                        fillValues[name] = s?.toString() ?: ""
                    }
                })
            }
            fillFieldsContainer.addView(input)
        }
    }

    private fun commitFilledPrompt() {
        val p = currentFillPrompt ?: return
        var body = p.body
        for (v in p.variables) {
            val value = fillValues[v] ?: p.variableDefaults[v] ?: ""
            body = body.replace("{{$v}}", value)
        }
        currentInputConnection?.commitText(body, 1)
        runCatching { store.appendUsage(p.id) }
        showListMode()
    }

    /** 시스템 키보드와 동일한 hold-to-repeat 백스페이스 (탭 바 우측 끝 통합). */
    @android.annotation.SuppressLint("ClickableViewAccessibility")
    private fun buildBackspaceButton(): View {
        val btn = ImageView(this).apply {
            setImageResource(R.drawable.ic_backspace)
            imageTintList = android.content.res.ColorStateList.valueOf(pal.textPrimary)
            background = rippleOver(rounded(pal.surfaceCommand, dp(8)), pal.rippleHighlight)
            scaleType = ImageView.ScaleType.CENTER
            setPadding(dp(8), dp(8), dp(8), dp(8))
            isClickable = true
            isFocusable = true
            contentDescription = "백스페이스"
        }

        val handler = Handler(Looper.getMainLooper())
        var startRunnable: Runnable? = null
        var repeatRunnable: Runnable? = null

        btn.setOnTouchListener { v, event ->
            when (event.actionMasked) {
                MotionEvent.ACTION_DOWN -> {
                    v.isPressed = true
                    currentInputConnection?.deleteSurroundingText(1, 0)
                    val start = Runnable {
                        val repeat = object : Runnable {
                            override fun run() {
                                currentInputConnection?.deleteSurroundingText(1, 0)
                                handler.postDelayed(this, 60)
                            }
                        }
                        repeatRunnable = repeat
                        handler.post(repeat)
                    }
                    startRunnable = start
                    handler.postDelayed(start, 400)
                    true
                }
                MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                    v.isPressed = false
                    startRunnable?.let { handler.removeCallbacks(it) }
                    repeatRunnable?.let { handler.removeCallbacks(it) }
                    startRunnable = null
                    repeatRunnable = null
                    true
                }
                else -> false
            }
        }
        return btn
    }

    // MARK: - Render

    private fun renderTabs() {
        if (!::tabContainer.isInitialized) return
        tabContainer.removeAllViews()
        val tabs = mutableListOf<Pair<Tab, String>>(
            Tab.Favorites to "즐겨찾기",
            Tab.Recent to "최근",
            Tab.All to "전체"
        )
        store.folders.forEach { tabs += Tab.Folder(it.id) to it.name }

        tabs.forEach { (tab, label) ->
            val active = tab == selectedTab
            val color: Int? = if (tab is Tab.Folder) folderColor(tab.id) else null

            // M3 FilterChip: 선택시 filled, 미선택시 outlined
            val chipBg = if (active) (color ?: pal.accent) else Color.TRANSPARENT
            val chipFg = if (active) {
                color?.let { onColorFor(it) } ?: pal.onAccent
            } else {
                pal.textPrimary
            }
            val chipStroke = if (active) Color.TRANSPARENT else pal.outline

            val baseDrawable = if (active) {
                rounded(chipBg, dp(8))
            } else {
                roundedStroke(chipBg, chipStroke, dp(8))
            }
            // chip 높이를 고정해서 활성/비활성 typeface 메트릭 차이로 인한 들쑥날쑥 제거
            val chipRoot = LinearLayout(this).apply {
                orientation = LinearLayout.HORIZONTAL
                gravity = Gravity.CENTER_VERTICAL
                background = rippleOver(baseDrawable, pal.rippleHighlight)
                setPadding(dp(16), 0, dp(16), 0)
                val lp = LinearLayout.LayoutParams(
                    ViewGroup.LayoutParams.WRAP_CONTENT,
                    dp(40)
                ).apply { setMargins(0, 0, dp(8), 0) }
                layoutParams = lp
                setOnClickListener {
                    selectedTab = tab
                    renderTabs()
                    renderList()
                }
            }
            if (!active && color != null) {
                chipRoot.addView(View(this).apply {
                    background = rounded(color, dp(8))
                    layoutParams = LinearLayout.LayoutParams(dp(8), dp(8)).apply {
                        setMargins(0, 0, dp(6), 0)
                    }
                })
            }
            chipRoot.addView(TextView(this).apply {
                text = label
                textSize = 13f
                setTextColor(chipFg)
                includeFontPadding = false
                gravity = Gravity.CENTER_VERTICAL
                if (active) setTypeface(typeface, android.graphics.Typeface.BOLD)
                layoutParams = LinearLayout.LayoutParams(
                    ViewGroup.LayoutParams.WRAP_CONTENT,
                    ViewGroup.LayoutParams.MATCH_PARENT
                )
            })
            tabContainer.addView(chipRoot)
        }
    }

    private fun renderList() {
        if (!::listContainer.isInitialized) return
        listContainer.removeAllViews()
        val items = filteredItems()
        if (items.isEmpty()) {
            emptyView.text = if (store.prompts.isEmpty())
                "프롬프트 지갑에 저장된 프롬프트가 없습니다"
            else "결과 없음"
            emptyView.visibility = View.VISIBLE
            listContainer.addView(emptyView)
            return
        }
        items.forEach { p ->
            listContainer.addView(buildCard(p))
        }
    }

    private fun filteredItems(): List<SnapshotPrompt> {
        return when (val t = selectedTab) {
            Tab.Favorites -> store.favorites()
            Tab.Recent -> store.recent()
            Tab.All -> store.filter(null, "")
            is Tab.Folder -> store.filter(t.id, "")
        }
    }

    private fun buildCard(p: SnapshotPrompt): View {
        val ctx = this
        // M3 Filled Card — surface 표면, 라운드 12dp, 가벼운 stroke
        val cardBg = pal.surface
        val cardFg = pal.textPrimary
        val cardMutedFg = pal.textMuted
        val cardMetaBg = pal.surfaceVariant
        val cardMetaFg = pal.textSecondary

        val card = LinearLayout(ctx).apply {
            orientation = LinearLayout.VERTICAL
            background = rippleOver(rounded(cardBg, dp(14)), pal.rippleHighlight)
            setPadding(dp(16), dp(14), dp(16), dp(14))
            val lp = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT
            ).apply { setMargins(0, 0, 0, dp(10)) }
            layoutParams = lp
            setOnClickListener {
                if (p.variables.isEmpty()) {
                    insertAndRecord(p, p.body)
                } else {
                    showFillMode(p)
                }
            }
        }
        val titleRow = LinearLayout(ctx).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
        }
        if (p.isPinned) {
            titleRow.addView(ImageView(ctx).apply {
                setImageResource(R.drawable.ic_pin)
                imageTintList = android.content.res.ColorStateList.valueOf(cardFg)
                layoutParams = LinearLayout.LayoutParams(dp(14), dp(14)).apply {
                    setMargins(0, 0, dp(6), 0)
                }
            })
        } else if (p.isFavorite) {
            titleRow.addView(TextView(ctx).apply {
                text = "★"
                setTextColor(cardFg)
                textSize = 12f
                layoutParams = LinearLayout.LayoutParams(
                    ViewGroup.LayoutParams.WRAP_CONTENT,
                    ViewGroup.LayoutParams.WRAP_CONTENT
                ).apply { setMargins(0, 0, dp(6), 0) }
            })
        }
        titleRow.addView(TextView(ctx).apply {
            text = p.displayTitle
            setTextColor(cardFg)
            textSize = 15f
            setTypeface(typeface, android.graphics.Typeface.BOLD)
            maxLines = 1
            ellipsize = android.text.TextUtils.TruncateAt.END
            layoutParams = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f)
        })
        if (p.variables.isNotEmpty()) {
            // M3 Assist chip 미니 버전
            titleRow.addView(TextView(ctx).apply {
                text = "{{ }} ${p.variables.size}"
                setTextColor(cardMetaFg)
                textSize = 11f
                background = rounded(cardMetaBg, dp(8))
                setPadding(dp(8), dp(2), dp(8), dp(2))
            })
        }
        card.addView(titleRow)
        card.addView(TextView(ctx).apply {
            text = p.preview
            setTextColor(cardMutedFg)
            textSize = 13f
            maxLines = 2
            ellipsize = android.text.TextUtils.TruncateAt.END
            val lp = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT
            ).apply { setMargins(0, dp(4), 0, 0) }
            layoutParams = lp
        })
        return card
    }

    private fun insertAndRecord(p: SnapshotPrompt, text: String) {
        currentInputConnection?.commitText(text, 1)
        runCatching { store.appendUsage(p.id) }
    }

    // MARK: - Helpers

    private fun dp(v: Int): Int {
        return TypedValue.applyDimension(
            TypedValue.COMPLEX_UNIT_DIP, v.toFloat(),
            resources.displayMetrics
        ).toInt()
    }

    private fun rounded(color: Int, radius: Int): GradientDrawable {
        return GradientDrawable().apply {
            setColor(color)
            cornerRadius = radius.toFloat()
        }
    }

    private fun roundedStroke(fill: Int, stroke: Int, radius: Int): GradientDrawable {
        return GradientDrawable().apply {
            setColor(fill)
            cornerRadius = radius.toFloat()
            setStroke(dp(1), stroke)
        }
    }

    /** M3 ripple — content 위에 highlight 색 ripple 오버레이. */
    private fun rippleOver(content: android.graphics.drawable.Drawable, highlight: Int): RippleDrawable {
        val colorList = android.content.res.ColorStateList.valueOf(highlight)
        return RippleDrawable(colorList, content, null)
    }

    /** 동그란 ripple — top app bar 액션 버튼용. */
    private fun circularRipple(highlight: Int): RippleDrawable {
        val colorList = android.content.res.ColorStateList.valueOf(highlight)
        val mask = GradientDrawable().apply {
            shape = GradientDrawable.OVAL
            setColor(Color.WHITE)
        }
        return RippleDrawable(colorList, null, mask)
    }

    private fun parseHex(hex: String?): Int? {
        if (hex.isNullOrBlank()) return null
        val s = if (hex.startsWith("#")) hex else "#$hex"
        return runCatching { Color.parseColor(s) }.getOrNull()
    }

    private fun onColorFor(argb: Int): Int {
        val r = Color.red(argb) / 255.0
        val g = Color.green(argb) / 255.0
        val b = Color.blue(argb) / 255.0
        val lum = 0.2126 * r + 0.7152 * g + 0.0722 * b
        return if (lum > 0.55) Color.BLACK else Color.WHITE
    }

    private fun folderColor(folderId: String?): Int? {
        if (folderId.isNullOrEmpty()) return null
        val folder = store.folders.firstOrNull { it.id == folderId } ?: return null
        return parseHex(folder.colorHex)
    }

    sealed class Tab {
        object Favorites : Tab()
        object Recent : Tab()
        object All : Tab()
        data class Folder(val id: String) : Tab()
    }
}
