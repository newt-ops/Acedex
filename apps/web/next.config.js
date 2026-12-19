/** @type {import('next').NextConfig} */
const nextConfig = {
  reactStrictMode: true,
  images: {
    unoptimized: true,
    remotePatterns: [
      { protocol: 'https', hostname: '**.alpha-cut.com' },
      { protocol: 'https', hostname: '**.r2.dev' },
    ],
  },
};

module.exports = nextConfig;
