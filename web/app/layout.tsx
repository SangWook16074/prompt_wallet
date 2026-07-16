import type { Metadata, Viewport } from "next";
import "./globals.css";

const SITE_URL = "https://promptwallet.app";
const TITLE = "Prompt Wallet — 프롬프트, 주머니에.";
const DESC =
  "ChatGPT·Claude·Gemini에서 본 좋은 프롬프트를 공유 시트 1탭으로 3초 만에 저장하고, 키보드 위 카드 1탭으로 5초 만에 다시 꺼내 쓰는 모바일 프롬프트 지갑. 백엔드 없이 100% 기기 안에 저장됩니다.";

export const metadata: Metadata = {
  metadataBase: new URL(SITE_URL),
  title: {
    default: TITLE,
    template: "%s — Prompt Wallet",
  },
  description: DESC,
  keywords: [
    "프롬프트 관리",
    "프롬프트 지갑",
    "Prompt Wallet",
    "ChatGPT 프롬프트 저장",
    "Claude 프롬프트",
    "AI 프롬프트 키보드",
    "prompt manager",
    "prompt keyboard",
  ],
  authors: [{ name: "Prompt Wallet" }],
  creator: "Prompt Wallet",
  alternates: { canonical: "/" },
  openGraph: {
    type: "website",
    locale: "ko_KR",
    url: SITE_URL,
    siteName: "Prompt Wallet",
    title: TITLE,
    description: DESC,
    images: [
      {
        url: "/og.svg",
        width: 1200,
        height: 630,
        alt: "Prompt Wallet — 프롬프트, 주머니에.",
      },
    ],
  },
  twitter: {
    card: "summary_large_image",
    title: TITLE,
    description: DESC,
    images: ["/og.svg"],
  },
  robots: { index: true, follow: true },
  icons: {
    icon: [{ url: "/icon.svg", type: "image/svg+xml" }],
    apple: [{ url: "/icon.svg" }],
  },
};

export const viewport: Viewport = {
  themeColor: "#000000",
  width: "device-width",
  initialScale: 1,
};

const jsonLd = {
  "@context": "https://schema.org",
  "@type": "SoftwareApplication",
  name: "Prompt Wallet",
  applicationCategory: "ProductivityApplication",
  operatingSystem: "iOS, Android",
  description: DESC,
  offers: { "@type": "Offer", price: "0", priceCurrency: "KRW" },
};

export default function RootLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  return (
    <html lang="ko">
      <body>
        <script
          type="application/ld+json"
          dangerouslySetInnerHTML={{ __html: JSON.stringify(jsonLd) }}
        />
        {children}
      </body>
    </html>
  );
}
