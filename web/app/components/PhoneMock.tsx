// 앱 folderPalette 색상 (AppPalette.folderPalette)
const cards = [
  {
    title: "후킹 카피 생성",
    body: "당신은 20년차 카피라이터입니다. {{product}}의 후킹 카피 5개를…",
    tag: "카피라이팅",
    color: "#3b82f6",
    hasVar: true,
  },
  {
    title: "코드 리뷰",
    body: "이 코드의 버그를 심각도 순으로 나열하고 최소 diff로 고쳐줘…",
    tag: "개발 · 리뷰",
    color: "#b8e635",
    hasVar: false,
  },
  {
    title: "Midjourney 프롬프트",
    body: "cinematic portrait, {{subject}}, soft rim light, 85mm…",
    tag: "이미지",
    color: "#ff4d8f",
    hasVar: true,
  },
  {
    title: "3문장 요약",
    body: "아래 글을 3문장으로 핵심만 요약해줘…",
    tag: "요약",
    color: "#2de5b0",
    hasVar: false,
  },
];

export function PhoneMock() {
  return (
    <div className="phone" aria-label="Prompt Wallet 앱 화면 미리보기" role="img">
      <div className="phone-notch" />
      <div className="phone-screen">
        <div className="screen-head">
          <div className="screen-title">내 프롬프트</div>
          <div className="screen-search">
            <span>⌕</span> 프롬프트 검색…
          </div>
        </div>

        <div className="card-list">
          {cards.map((c) => (
            <div className="wallet-card" key={c.title}>
              <div className="wc-title">{c.title}</div>
              <div className="wc-body">{c.body}</div>
              <div className="wc-meta">
                <span className="wc-dot" style={{ background: c.color }} />
                <span className="wc-tag">{c.tag}</span>
                {c.hasVar && <span className="wc-var">{"{{ }}"}</span>}
              </div>
            </div>
          ))}
        </div>

        {/* keyboard extension mock */}
        <div className="kbd">
          <div className="kbd-label">Prompt Wallet · Keyboard</div>
          <div className="kbd-cards">
            <span className="kbd-chip">
              <span className="cdot" style={{ background: "#3b82f6" }} />
              카피
            </span>
            <span className="kbd-chip">
              <span className="cdot" style={{ background: "#ff4d8f" }} />
              이미지
            </span>
            <span className="kbd-chip">
              <span className="cdot" style={{ background: "#2de5b0" }} />
              요약
            </span>
            <span className="kbd-chip">
              <span className="cdot" style={{ background: "#ff8a3d" }} />
              번역
            </span>
          </div>
          <div className="kbd-rows">
            <div className="kbd-row">
              {Array.from({ length: 10 }).map((_, i) => (
                <span className="key" key={i} />
              ))}
            </div>
            <div className="kbd-row">
              {Array.from({ length: 9 }).map((_, i) => (
                <span className="key" key={i} />
              ))}
            </div>
            <div className="kbd-row">
              {Array.from({ length: 7 }).map((_, i) => (
                <span className="key" key={i} />
              ))}
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}
