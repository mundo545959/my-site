import "./globals.css";
import type { Metadata } from "next";
export const metadata: Metadata = { title: "ENEM Evolution", description: "Sua jornada de preparação para o ENEM." };
export default function RootLayout({children}:{children:React.ReactNode}) {
  return <html lang="pt-BR"><body>{children}</body></html>;
}
