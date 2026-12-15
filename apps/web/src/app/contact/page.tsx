'use client';

import React, { useState } from 'react';
import { SiteNavbar } from '../../components/layout/SiteNavbar';
import { SiteFooter } from '../../components/layout/SiteFooter';
import { HugeiconsIcon } from '@hugeicons/react';
import {
  CheckmarkCircle02Icon,
  Mail01Icon,
  Location01Icon,
  ShieldCheckIcon,
} from '@hugeicons/core-free-icons';

export default function ContactPage() {
  const [name, setName] = useState('');
  const [contact, setContact] = useState('');
  const [topic, setTopic] = useState('Student Support');
  const [message, setMessage] = useState('');
  const [submitted, setSubmitted] = useState(false);

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    if (!name.trim() || !contact.trim() || !message.trim()) return;
    setSubmitted(true);
  };

  return (
    <div className="min-h-screen flex flex-col">
      <SiteNavbar />

      <main className="flex-1 max-w-5xl w-full mx-auto px-4 sm:px-6 lg:px-8 pt-12 pb-20 sm:pt-16">
        <div className="max-w-2xl mb-10">
          <h1 className="font-display text-[32px] sm:text-[42px] font-extrabold tracking-[-0.03em] text-[#111C16] dark:text-[#F2F6F3]">
            Contact Us
          </h1>
          <p className="mt-3 text-[15.5px] leading-relaxed text-[#5D665D] dark:text-[#93A89B]">
            Questions about student accounts, QR verification, school partnerships,
            or contributing curriculum materials? Reach out directly.
          </p>
        </div>

        <div className="grid grid-cols-1 lg:grid-cols-12 gap-8">
          {/* Contact Channels */}
          <div className="lg:col-span-5 space-y-4">
            <div className="rounded-[20px] bg-white dark:bg-[#0F1A14] border border-[#DFE5DF] dark:border-[#1F3428] p-5 flex items-start gap-3.5">
              <div className="w-10 h-10 rounded-[12px] bg-[#E5F0E7] dark:bg-[#123121] flex items-center justify-center text-[#036D3D] dark:text-[#4ADE80] shrink-0">
                <HugeiconsIcon icon={Mail01Icon} size={19} strokeWidth={1.9} />
              </div>
              <div>
                <h2 className="text-[14.5px] font-bold text-[#111C16] dark:text-[#F2F6F3]">
                  Support Email
                </h2>
                <p className="text-[13.5px] font-mono text-[#036D3D] dark:text-[#4ADE80] mt-0.5">
                  support@acedex.edu.et
                </p>
                <p className="text-[12.5px] text-[#5D665D] dark:text-[#93A89B] mt-1">
                  Typical response within 24 hours.
                </p>
              </div>
            </div>

            <div className="rounded-[20px] bg-white dark:bg-[#0F1A14] border border-[#DFE5DF] dark:border-[#1F3428] p-5 flex items-start gap-3.5">
              <div className="w-10 h-10 rounded-[12px] bg-[#E5F0E7] dark:bg-[#123121] flex items-center justify-center text-[#036D3D] dark:text-[#4ADE80] shrink-0">
                <HugeiconsIcon icon={Location01Icon} size={19} strokeWidth={1.9} />
              </div>
              <div>
                <h2 className="text-[14.5px] font-bold text-[#111C16] dark:text-[#F2F6F3]">
                  Location
                </h2>
                <p className="text-[13.5px] text-[#5D665D] dark:text-[#93A89B] mt-0.5">
                  Addis Ababa, Ethiopia
                </p>
              </div>
            </div>

            <div className="rounded-[20px] bg-white dark:bg-[#0F1A14] border border-[#DFE5DF] dark:border-[#1F3428] p-5 flex items-start gap-3.5">
              <div className="w-10 h-10 rounded-[12px] bg-[#E5F0E7] dark:bg-[#123121] flex items-center justify-center text-[#036D3D] dark:text-[#4ADE80] shrink-0">
                <HugeiconsIcon icon={ShieldCheckIcon} size={19} strokeWidth={1.9} />
              </div>
              <div>
                <h2 className="text-[14.5px] font-bold text-[#111C16] dark:text-[#F2F6F3]">
                  School &amp; Verification Support
                </h2>
                <p className="text-[13px] leading-relaxed text-[#5D665D] dark:text-[#93A89B] mt-0.5">
                  For bulk student onboarding or verifying exam center credentials,
                  select School Partnership in the form.
                </p>
              </div>
            </div>
          </div>

          {/* Interactive Message Form */}
          <div className="lg:col-span-7">
            <div className="rounded-[24px] bg-white dark:bg-[#0F1A14] border border-[#DFE5DF] dark:border-[#1F3428] p-6 sm:p-8">
              {submitted ? (
                <div className="py-10 text-center space-y-3">
                  <div className="w-12 h-12 mx-auto rounded-full bg-[#E5F0E7] dark:bg-[#123121] flex items-center justify-center text-[#036D3D] dark:text-[#4ADE80]">
                    <HugeiconsIcon icon={CheckmarkCircle02Icon} size={26} strokeWidth={2} />
                  </div>
                  <h2 className="font-display text-[20px] font-extrabold text-[#111C16] dark:text-[#F2F6F3]">
                    Message Received
                  </h2>
                  <p className="text-[14px] text-[#5D665D] dark:text-[#93A89B] max-w-md mx-auto">
                    Thank you, {name}. Our team has logged your {topic.toLowerCase()} inquiry and will respond to {contact}.
                  </p>
                  <button
                    type="button"
                    onClick={() => {
                      setSubmitted(false);
                      setMessage('');
                    }}
                    className="mt-2 px-5 py-2 rounded-full border border-[#DFE5DF] dark:border-[#1F3428] text-[13px] font-semibold text-[#111C16] dark:text-[#F2F6F3] cursor-pointer"
                  >
                    Send Another Message
                  </button>
                </div>
              ) : (
                <form onSubmit={handleSubmit} className="space-y-4">
                  <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
                    <div>
                      <label className="block text-[12px] font-semibold text-[#5D665D] dark:text-[#93A89B] mb-1.5">
                        Full Name
                      </label>
                      <input
                        type="text"
                        required
                        value={name}
                        onChange={(e) => setName(e.target.value)}
                        placeholder="Abebe Bikila"
                        className="w-full h-11 px-3.5 rounded-[12px] bg-[#FCFBF8] dark:bg-[#080F0B] border border-[#DFE5DF] dark:border-[#1F3428] text-[14px] text-[#111C16] dark:text-[#F2F6F3] focus:outline-none focus:border-[#036D3D] dark:focus:border-[#4ADE80]"
                      />
                    </div>
                    <div>
                      <label className="block text-[12px] font-semibold text-[#5D665D] dark:text-[#93A89B] mb-1.5">
                        Email or Phone
                      </label>
                      <input
                        type="text"
                        required
                        value={contact}
                        onChange={(e) => setContact(e.target.value)}
                        placeholder="+251 912 345 678"
                        className="w-full h-11 px-3.5 rounded-[12px] bg-[#FCFBF8] dark:bg-[#080F0B] border border-[#DFE5DF] dark:border-[#1F3428] text-[14px] text-[#111C16] dark:text-[#F2F6F3] focus:outline-none focus:border-[#036D3D] dark:focus:border-[#4ADE80]"
                      />
                    </div>
                  </div>

                  <div>
                    <label className="block text-[12px] font-semibold text-[#5D665D] dark:text-[#93A89B] mb-1.5">
                      Topic
                    </label>
                    <select
                      value={topic}
                      onChange={(e) => setTopic(e.target.value)}
                      className="w-full h-11 px-3.5 rounded-[12px] bg-[#FCFBF8] dark:bg-[#080F0B] border border-[#DFE5DF] dark:border-[#1F3428] text-[14px] text-[#111C16] dark:text-[#F2F6F3] focus:outline-none focus:border-[#036D3D] dark:focus:border-[#4ADE80]"
                    >
                      <option value="Student Support">Student Support</option>
                      <option value="School Partnership">School Partnership</option>
                      <option value="Content Contribution">Content Contribution</option>
                      <option value="Account & Privacy">Account &amp; Privacy</option>
                    </select>
                  </div>

                  <div>
                    <label className="block text-[12px] font-semibold text-[#5D665D] dark:text-[#93A89B] mb-1.5">
                      Message
                    </label>
                    <textarea
                      required
                      rows={4}
                      value={message}
                      onChange={(e) => setMessage(e.target.value)}
                      placeholder="How can we help?"
                      className="w-full p-3.5 rounded-[12px] bg-[#FCFBF8] dark:bg-[#080F0B] border border-[#DFE5DF] dark:border-[#1F3428] text-[14px] text-[#111C16] dark:text-[#F2F6F3] focus:outline-none focus:border-[#036D3D] dark:focus:border-[#4ADE80]"
                    />
                  </div>

                  <button
                    type="submit"
                    className="w-full h-11 rounded-full bg-[#036D3D] dark:bg-[#0A874E] hover:bg-[#02532E] dark:hover:bg-[#0C9C5B] text-[#F4FDF7] text-[14px] font-semibold transition-colors cursor-pointer"
                  >
                    Send Message
                  </button>
                </form>
              )}
            </div>
          </div>
        </div>
      </main>

      <SiteFooter />
    </div>
  );
}
