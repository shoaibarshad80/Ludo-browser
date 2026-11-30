import type { Metadata, Viewport } from "next";
import { Geist, Geist_Mono, Lilita_One } from "next/font/google";
import "./globals.css";
import "./ludo-theme.css";
import { Toaster } from "@/components/ui/toaster";

const geistSans = Geist({
  variable: "--font-geist-sans",
  subsets: ["latin"],
});

const geistMono = Geist_Mono({
  variable: "--font-geist-mono",
  subsets: ["latin"],
});

const lilita = Lilita_One({
  weight: "400",
  variable: "--font-lilita",
  subsets: ["latin"],
});

export const viewport: Viewport = {
  width: "device-width",
  initialScale: 1,
  maximumScale: 1,
  userScalable: false,
  themeColor: "#070a18",
};

// static-export base path (also used by the SW registration + manifest links)
const BP = process.env.BASE_PATH || "";

export const metadata: Metadata = {
  title: "Ludo Royale — Premium Multiplayer Ludo",
  description: "Ludo Royale: premium multiplayer Ludo — play vs Computer, Pass & Play offline, or Online with bets, emotes and chat. Web now, mobile later.",
  keywords: ["Ludo", "Ludo Royale", "board game", "multiplayer", "dice game"],
  // Stable icon URLs from public/ (no hashed query strings) so browsers cache
  // and save them: favicon.ico, apple-touch-icon.png, icon-192/512 + maskable
  // set declared in manifest.webmanifest (PWA-installable app icon).
  icons: {
    icon: [
      { url: `${BP}/favicon.ico`, type: "image/x-icon" },
      { url: `${BP}/favicon-32.png`, sizes: "32x32", type: "image/png" },
      { url: `${BP}/icon-192.png`, sizes: "192x192", type: "image/png" },
    ],
    apple: [{ url: `${BP}/apple-touch-icon.png`, sizes: "180x180", type: "image/png" }],
  },
  manifest: `${BP}/manifest.webmanifest`,
  appleWebApp: {
    capable: true,
    statusBarStyle: "black-translucent",
    title: "Ludo Royale",
  },
  openGraph: {
    title: "Ludo Royale",
    description: "Premium Ludo with bets, emotes and online rooms",
    type: "website",
  },
};

export default function RootLayout({
  children,
}: Readonly<{
  children: React.ReactNode;
}>) {
  return (
    <html lang="en" suppressHydrationWarning>
      <body
        className={`${geistSans.variable} ${geistMono.variable} ${lilita.variable} antialiased bg-background text-foreground`}
      >
        {/* Inline service-worker registration: saves the shell, icons and all
            static assets on-device so repeat visits load instantly and the
            game still opens offline. Registered after window load so it never
            competes with first boot. */}
        <script
          id="ludo-sw-register"
          dangerouslySetInnerHTML={{
            __html: `(function(){if(!('serviceWorker' in navigator))return;var BP='${BP}';window.addEventListener('load',function(){setTimeout(function(){navigator.serviceWorker.register(BP+'/sw.js').catch(function(){})},1200)})})();`,
          }}
        />
        {/* Inline boot watchdog: if the app JS chunks stall and React never boots,
            offer a reload path. Runs independently of the app bundle. */}
        <script
          id="ludo-boot-watchdog"
          dangerouslySetInnerHTML={{
            __html: `(function(){setTimeout(function(){if(window.__LUDO_BOOTED)return;var b=document.createElement('div');b.id='ludo-slow-banner';b.setAttribute('onclick','location.reload()');b.style.cssText='position:fixed;left:12px;right:12px;bottom:18px;z-index:99999;display:flex;align-items:center;justify-content:space-between;gap:10px;padding:12px 16px;border-radius:16px;background:rgba(10,13,34,.94);color:#fff;font-family:system-ui,-apple-system,sans-serif;font-size:13px;box-shadow:0 8px 24px rgba(0,0,0,.5);cursor:pointer';b.innerHTML='<span>Slow connection — taking too long?</span><b style="color:#ffc94d">RELOAD</b>';document.body.appendChild(b)},10000)})();`,
          }}
        />
        {children}
        <Toaster />
      </body>
    </html>
  );
}
