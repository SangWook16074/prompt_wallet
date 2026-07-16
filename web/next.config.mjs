/** @type {import('next').NextConfig} */
const nextConfig = {
  // 정적 사이트로 export → SEO 친화적, 어떤 정적 호스팅(Firebase Hosting, Vercel, S3 등)에도 배포 가능
  output: 'export',
  // 정적 export에서는 next/image 최적화 서버가 없으므로 unoptimized
  images: { unoptimized: true },
  // 정적 호스팅에서 /about → /about/index.html 로 잘 매칭되도록 trailing slash
  trailingSlash: true,
  reactStrictMode: true,
};

export default nextConfig;
