import React from 'react';
import Link from 'next/link';

export function SiteFooter() {
  return (
    <footer className="border-t border-[#DFE5DF] dark:border-[#1F3428] bg-[#FCFBF8] dark:bg-[#080F0B] transition-colors duration-200">
      <div className="max-w-6xl mx-auto px-4 sm:px-6 lg:px-8 py-12">
        <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-8">
          {/* Brand Summary */}
          <div className="sm:col-span-2 lg:col-span-1 space-y-3">
            <Link href="/" className="inline-flex items-center gap-2.5">
              <img
                src="/images/acedex-logo.png"
                alt="Acedex"
                className="w-7 h-7 rounded-[8px] object-contain"
              />
              <span className="font-display text-[19px] font-extrabold tracking-[-0.03em] text-[#036D3D] dark:text-[#4ADE80]">
                ACEDEX
              </span>
            </Link>
            <p className="text-[13.5px] leading-relaxed text-[#5D665D] dark:text-[#93A89B]">
              Focused EUEE study companion, offline assessments, and verifiable
              digital credentials for Ethiopian Grades 9–12 students.
            </p>
          </div>

          {/* Platform */}
          <div>
            <h3 className="text-[12.5px] font-bold tracking-[0.04em] uppercase text-[#111C16] dark:text-[#F2F6F3] mb-3">
              Platform
            </h3>
            <ul className="space-y-2 text-[13.5px]">
              <li>
                <Link
                  href="/"
                  className="text-[#5D665D] dark:text-[#93A89B] hover:text-[#036D3D] dark:hover:text-[#4ADE80] transition-colors"
                >
                  Home
                </Link>
              </li>
              <li>
                <Link
                  href="/verify"
                  className="text-[#5D665D] dark:text-[#93A89B] hover:text-[#036D3D] dark:hover:text-[#4ADE80] transition-colors"
                >
                  Verify Pass
                </Link>
              </li>
              <li>
                <Link
                  href="/portal"
                  className="text-[#5D665D] dark:text-[#93A89B] hover:text-[#036D3D] dark:hover:text-[#4ADE80] transition-colors"
                >
                  Contributor Portal
                </Link>
              </li>
            </ul>
          </div>

          {/* Company */}
          <div>
            <h3 className="text-[12.5px] font-bold tracking-[0.04em] uppercase text-[#111C16] dark:text-[#F2F6F3] mb-3">
              Company
            </h3>
            <ul className="space-y-2 text-[13.5px]">
              <li>
                <Link
                  href="/about"
                  className="text-[#5D665D] dark:text-[#93A89B] hover:text-[#036D3D] dark:hover:text-[#4ADE80] transition-colors"
                >
                  About Us
                </Link>
              </li>
              <li>
                <Link
                  href="/contact"
                  className="text-[#5D665D] dark:text-[#93A89B] hover:text-[#036D3D] dark:hover:text-[#4ADE80] transition-colors"
                >
                  Contact
                </Link>
              </li>
            </ul>
          </div>

          {/* Legal */}
          <div>
            <h3 className="text-[12.5px] font-bold tracking-[0.04em] uppercase text-[#111C16] dark:text-[#F2F6F3] mb-3">
              Legal
            </h3>
            <ul className="space-y-2 text-[13.5px]">
              <li>
                <Link
                  href="/privacy"
                  className="text-[#5D665D] dark:text-[#93A89B] hover:text-[#036D3D] dark:hover:text-[#4ADE80] transition-colors"
                >
                  Privacy Policy
                </Link>
              </li>
              <li>
                <Link
                  href="/terms"
                  className="text-[#5D665D] dark:text-[#93A89B] hover:text-[#036D3D] dark:hover:text-[#4ADE80] transition-colors"
                >
                  Terms of Service
                </Link>
              </li>
            </ul>
          </div>
        </div>

        <div className="mt-10 pt-6 border-t border-[#DFE5DF] dark:border-[#1F3428] flex flex-col sm:flex-row items-start sm:items-center justify-between gap-3 text-[12.5px] text-[#5D665D] dark:text-[#93A89B]">
          <span>&copy; {new Date().getFullYear()} Acedex Education. Built for Ethiopia.</span>
          <span>support@acedex.edu.et</span>
        </div>
      </div>
    </footer>
  );
}
