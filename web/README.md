# Prompt Wallet — 소개 웹페이지

Flutter 앱 `Prompt Wallet`의 마케팅/소개 랜딩 페이지입니다.
**Next.js(App Router) + React 19** 로 만들었고, **정적 사이트로 export** 하기 때문에
SEO(메타/OG/JSON-LD/sitemap/robots)와 렌더링 성능을 모두 확보합니다.

## 왜 별도 프로젝트인가

앱 UI는 Flutter, 소개 페이지는 React/Next.js로 분리되어 있습니다.
Flutter 웹 렌더링 대비 초기 로딩·SEO·Lighthouse 점수가 크게 유리합니다.
이 디렉터리(`web/`)만 독립적으로 빌드/배포하면 됩니다.

## 개발

```bash
cd web
npm install
npm run dev      # http://localhost:3000
```

## 빌드 (정적 export)

```bash
cd web
npm run build    # → web/out/ 에 완전한 정적 사이트 생성
```

`web/out/` 안에 `index.html`, `sitemap.xml`, `robots.txt`, 정적 에셋이 모두 들어갑니다.
어떤 정적 호스팅에도 그대로 올릴 수 있습니다.

## 배포 옵션

### Firebase Hosting (이미 Firebase 프로젝트 사용 중)

프로젝트 루트에 아래 `firebase-hosting.json` 같은 설정을 만들고 배포하거나,
`firebase init hosting` 시 public 디렉터리를 `web/out` 으로 지정하세요.

```jsonc
// hosting 설정 예시
{
  "hosting": {
    "public": "web/out",
    "ignore": ["firebase.json", "**/.*", "**/node_modules/**"],
    "rewrites": []
  }
}
```

```bash
cd web && npm run build
firebase deploy --only hosting
```

### Vercel

`web/` 를 루트로 지정하면 자동 인식됩니다 (`output: 'export'` 그대로 동작).

## 구조

```
web/
├── app/
│   ├── layout.tsx        # SEO 메타데이터 / OG / JSON-LD
│   ├── page.tsx          # 랜딩 섹션 (Hero, Rules, Features, How, Privacy, CTA)
│   ├── globals.css       # 디자인 시스템 (블랙 모노크롬 + 일렉트릭 블루)
│   ├── robots.ts         # /robots.txt
│   ├── sitemap.ts        # /sitemap.xml
│   └── components/
│       └── PhoneMock.tsx # 앱 화면/키보드 목업
├── public/
│   ├── icon.svg          # 파비콘 (앱 아이콘 모티프)
│   └── og.svg            # Open Graph 이미지
└── next.config.mjs       # output: 'export'
```

## 디자인

앱 아이콘 톤을 그대로 계승 — **블랙 배경 모노크롬 + 일렉트릭 블루 액센트**,
폴더 카드에는 앱과 동일한 펑키 팝 컬러(핑크/라임/탠저린)를 사용합니다.
