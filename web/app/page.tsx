import { PhoneMock } from "./components/PhoneMock";

const BrandMark = () => (
  <svg
    className="brand-mark"
    viewBox="0 0 32 32"
    fill="none"
    aria-hidden="true"
  >
    <rect width="32" height="32" rx="7" fill="#0a0a0a" />
    <rect
      x="6"
      y="9"
      width="18"
      height="12"
      rx="3"
      transform="rotate(-8 6 9)"
      fill="#3b82f6"
    />
    <rect x="9" y="13" width="17" height="11" rx="3" fill="#f5f5f5" />
    <rect x="12" y="16.5" width="11" height="1.6" rx="0.8" fill="#0a0a0a" />
    <rect x="12" y="19.4" width="8" height="1.6" rx="0.8" fill="#0a0a0a" />
  </svg>
);

// 앱 folderPalette 그대로 (AppPalette.folderPalette)
const POP = [
  "#3b82f6",
  "#ff4d8f",
  "#b8e635",
  "#ff8a3d",
  "#2de5b0",
  "#ff6b6b",
  "#9b5de5",
  "#00d4ff",
];

const features = [
  {
    title: "공유 시트 1탭 저장",
    desc: "ChatGPT·Claude·Gemini 어디서든 공유 → Prompt Wallet. 추가 입력 0번, 3초면 지갑에 들어옵니다.",
  },
  {
    title: "키보드 익스텐션 재사용",
    desc: "입력창 위 카드 한 장을 탭하면 프롬프트가 바로 삽입됩니다. 앱을 열 필요조차 없어요.",
  },
  {
    title: "즉시 전문 검색",
    code: "FTS5",
    desc: "SQLite 풀텍스트 검색. “그 X로 시작하는 카피 프롬프트”를 한 번에 찾습니다.",
  },
  {
    title: "변수 치환",
    code: "{{topic}}",
    desc: "재사용할 프롬프트에 변수를 심어두면, 꺼낼 때 상황에 맞는 값만 갈아 끼웁니다.",
  },
  {
    title: "카드지갑처럼 폴더 분류",
    desc: "폴더마다 팝 컬러 점으로 구분하세요. 물리 카드지갑을 넘기듯 프롬프트를 넘깁니다.",
  },
  {
    title: "출처 자동 보존",
    desc: "어디서 온 프롬프트인지 맥락이 함께 저장됩니다. 다시 볼 때 출처를 잃지 않아요.",
  },
];

const steps = [
  {
    t: "보면 담는다",
    d: "모바일에서 좋은 프롬프트를 만나면 공유 버튼 → Prompt Wallet. 스크린샷 폴더에서 길 잃을 일이 없습니다.",
  },
  {
    t: "지갑에 쌓인다",
    d: "폴더·태그·변수로 자동 구조화되어 내 기기 안에 정리됩니다. 백엔드도, 로그인도 필요 없습니다.",
  },
  {
    t: "키보드에서 꺼낸다",
    d: "다음에 AI 입력창을 열면, 키보드 위 카드 1탭으로 그 프롬프트가 그대로 들어옵니다.",
  },
];

export default function Home() {
  return (
    <>
      {/* NAV */}
      <nav className="nav">
        <div className="container nav-inner">
          <a className="brand" href="#top">
            <BrandMark />
            Prompt Wallet
          </a>
          <div className="nav-links">
            <a href="#features">기능</a>
            <a href="#how">사용법</a>
            <a href="#privacy">프라이버시</a>
          </div>
          <a className="nav-cta" href="#download">
            다운로드
          </a>
        </div>
      </nav>

      {/* HERO */}
      <section className="hero" id="top">
        <div className="container hero-grid">
          <div>
            <h1>
              프롬프트,
              <br />
              주머니에.
            </h1>
            <p className="sub">
              흩어진 AI 프롬프트, 이제 주머니 속 지갑에.
              <br />
              좋은 걸 봤을 땐 <b>한 번에 저장</b>, 다시 쓸 땐 키보드에서{" "}
              <b>바로 꺼내기</b>.
            </p>
            <div className="hero-cta">
              <a className="btn btn-primary" href="#download">
                App Store
              </a>
              <a className="btn btn-ghost" href="#download">
                Google Play
              </a>
            </div>
          </div>
          <div className="hero-visual">
            <PhoneMock />
          </div>
        </div>
      </section>

      {/* TWO RULES */}
      <section className="sec" id="rules">
        <div className="container">
          <div className="sec-head">
            <h2>딱 두 가지만 지킵니다</h2>
            <p>
              이 두 규칙을 깨는 기능은 채택하지 않습니다. 저장과 검색의 마찰을
              0으로.
            </p>
          </div>
          <div className="rules">
            <div className="rule-card glass">
              <div className="rule-num">RULE_01</div>
              <div className="rule-time">
                3<span>초</span>
              </div>
              <h3>저장 3초 룰</h3>
              <p>
                공유 시트에서 한 손으로, 추가 입력 0번. 좋은 프롬프트를 보는
                즉시 지갑에 들어옵니다.
              </p>
            </div>
            <div className="rule-card glass">
              <div className="rule-num">RULE_02</div>
              <div className="rule-time">
                5<span>초</span>
              </div>
              <h3>재사용 5초 룰</h3>
              <p>
                AI 입력창에서 키보드 위 카드 1탭으로 삽입. 앱을 열지 않고도
                바로 다시 씁니다.
              </p>
            </div>
          </div>
        </div>
      </section>

      {/* FEATURES */}
      <section className="sec" id="features">
        <div className="container">
          <div className="sec-head">
            <h2>흩어진 프롬프트를 위한 전용 지갑</h2>
            <p>
              메모 앱도, 노션 데이터베이스도 아닌 — 모바일에서 태어난 프롬프트
              전용 도구.
            </p>
          </div>
          <div className="features">
            {features.map((f, i) => (
              <div className="feature" key={f.title}>
                <span className="fnum">
                  {String(i + 1).padStart(2, "0")}
                </span>
                <h3>
                  {f.title}
                  {f.code ? (
                    <>
                      {" "}
                      <code>{f.code}</code>
                    </>
                  ) : null}
                </h3>
                <p>{f.desc}</p>
              </div>
            ))}
          </div>
        </div>
      </section>

      {/* HOW */}
      <section className="sec" id="how">
        <div className="container">
          <div className="sec-head">
            <h2>보면 담고, 키보드에서 꺼낸다</h2>
            <p>세 단계, 그 이상은 없습니다.</p>
          </div>
          <div className="steps">
            {steps.map((s, i) => (
              <div className="step" key={s.t}>
                <div className="step-idx">
                  {String(i + 1).padStart(2, "0")} —
                </div>
                <h3>{s.t}</h3>
                <p>{s.d}</p>
              </div>
            ))}
          </div>
          <div className="palette-row" aria-hidden="true">
            {POP.map((c) => (
              <span
                className="swatch"
                key={c}
                style={{ background: c }}
              />
            ))}
          </div>
        </div>
      </section>

      {/* PRIVACY */}
      <section className="sec" id="privacy">
        <div className="container">
          <div className="privacy glass">
            <div>
              <h3>당신의 프롬프트는 당신의 기기에만.</h3>
              <p>
                백엔드 서버가 없습니다. 모든 프롬프트는 기기 안 로컬 SQLite에
                저장되고, 어디에도 전송되지 않습니다. 로그인도 필요 없습니다.
              </p>
            </div>
            <div className="badges">
              <span className="pill">local_only</span>
              <span className="pill">no_account</span>
              <span className="pill">offline</span>
            </div>
          </div>
        </div>
      </section>

      {/* CTA */}
      <section className="cta" id="download">
        <div className="container">
          <h2>좋은 프롬프트를 두 번 다시 잃지 마세요</h2>
          <p>지금 Prompt Wallet을 받고, 다음 프롬프트부터 지갑에 담으세요.</p>
          <div className="hero-cta">
            <a className="btn btn-primary" href="#">
              App Store에서 받기
            </a>
            <a className="btn btn-ghost" href="#">
              Google Play에서 받기
            </a>
          </div>
        </div>
      </section>

      {/* FOOTER */}
      <footer>
        <div className="container footer-inner">
          <div className="brand" style={{ fontSize: 14 }}>
            <BrandMark />
            Prompt Wallet
          </div>
          <div className="mono">© 2026 Prompt Wallet · 프롬프트, 주머니에.</div>
          <div style={{ display: "flex", gap: 18 }}>
            <a href="#privacy">프라이버시</a>
            <a href="#features">기능</a>
            <a href="#download">다운로드</a>
          </div>
        </div>
      </footer>
    </>
  );
}
