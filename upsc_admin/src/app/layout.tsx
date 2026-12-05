import type { Metadata } from 'next';
import './globals.css';
export const metadata: Metadata = { title: 'UPSC Admin', description: 'Question bank administration' };
export default function RootLayout({ children }: Readonly<{ children: React.ReactNode }>) { return <html lang="en"><body>{children}</body></html>; }
