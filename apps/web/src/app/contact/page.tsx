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
          <h1 className="font-display text-[32px] sm:text-[42px] font-extrabold tracking-[-0.03em] text-foreground">
            Contact Us
          </h1>
          <p className="mt-3 text-[15.5px] leading-relaxed text-muted-foreground">
            Questions about student accounts, QR verification, school partnerships,
            or contributing curriculum materials? Reach out directly.
          </p>
        </div>

        <div className="grid grid-cols-1 lg:grid-cols-12 gap-8">
          {/* Contact Channels */}
          <div className="lg:col-span-5 space-y-4">
            <div className="rounded-[20px] bg-card border border-border p-5 flex items-start gap-3.5">
              <div className="w-10 h-10 rounded-[12px] bg-secondary border border-border flex items-center justify-center text-[#036D3D] dark:text-[#34D399] shrink-0">
                <HugeiconsIcon icon={Mail01Icon} size={19} strokeWidth={1.9} />
              </div>
              <div>
                <h2 className="text-[14.5px] font-bold text-foreground">
                  Support Email
                </h2>
                <p className="text-[13.5px] font-mono text-[#036D3D] dark:text-[#34D399] mt-0.5">
                  support@acedex.edu.et
                </p>
                <p className="text-[12.5px] text-muted-foreground mt-1">
                  Typical response within 24 hours.
                </p>
              </div>
            </div>

            <div className="rounded-[20px] bg-card border border-border p-5 flex items-start gap-3.5">
              <div className="w-10 h-10 rounded-[12px] bg-secondary border border-border flex items-center justify-center text-[#036D3D] dark:text-[#34D399] shrink-0">
                <HugeiconsIcon icon={Location01Icon} size={19} strokeWidth={1.9} />
              </div>
              <div>
                <h2 className="text-[14.5px] font-bold text-foreground">
                  Location
                </h2>
                <p className="text-[13.5px] text-muted-foreground mt-0.5">
                  Tepi, Ethiopia
                </p>
              </div>
            </div>

            <div className="rounded-[20px] bg-card border border-border p-5 flex items-start gap-3.5">
              <div className="w-10 h-10 rounded-[12px] bg-secondary border border-border flex items-center justify-center text-[#036D3D] dark:text-[#34D399] shrink-0">
                <HugeiconsIcon icon={ShieldCheckIcon} size={19} strokeWidth={1.9} />
              </div>
              <div>
                <h2 className="text-[14.5px] font-bold text-foreground">
                  School &amp; Verification Support
                </h2>
                <p className="text-[13px] leading-relaxed text-muted-foreground mt-0.5">
                  For bulk student onboarding or verifying exam center credentials,
                  select School Partnership in the form.
                </p>
              </div>
            </div>
          </div>

          {/* Interactive Message Form */}
          <div className="lg:col-span-7">
            <div className="rounded-[24px] bg-card border border-border p-6 sm:p-8">
              {submitted ? (
                <div className="py-10 text-center space-y-3">
                  <div className="w-12 h-12 mx-auto rounded-full bg-secondary border border-border flex items-center justify-center text-[#036D3D] dark:text-[#34D399]">
                    <HugeiconsIcon icon={CheckmarkCircle02Icon} size={26} strokeWidth={2} />
                  </div>
                  <h2 className="font-display text-[20px] font-extrabold text-foreground">
                    Message Received
                  </h2>
                  <p className="text-[14px] text-muted-foreground max-w-md mx-auto">
                    Thank you, {name}. Our team has logged your {topic.toLowerCase()} inquiry and will respond to {contact}.
                  </p>
                  <button
                    type="button"
                    onClick={() => {
                      setSubmitted(false);
                      setMessage('');
                    }}
                    className="mt-2 px-5 py-2 rounded-full border border-border text-[13px] font-semibold text-foreground cursor-pointer"
                  >
                    Send Another Message
                  </button>
                </div>
              ) : (
                <form onSubmit={handleSubmit} className="space-y-4">
                  <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
                    <div>
                      <label className="block text-[12px] font-semibold text-muted-foreground mb-1.5">
                        Full Name
                      </label>
                      <input
                        type="text"
                        required
                        value={name}
                        onChange={(e) => setName(e.target.value)}
                        placeholder="Abebe Bikila"
                        className="w-full h-11 px-3.5 rounded-[12px] bg-secondary border border-border text-[14px] text-foreground focus:outline-none focus:border-[#036D3D] dark:focus:border-[#34D399]"
                      />
                    </div>
                    <div>
                      <label className="block text-[12px] font-semibold text-muted-foreground mb-1.5">
                        Email or Phone
                      </label>
                      <input
                        type="text"
                        required
                        value={contact}
                        onChange={(e) => setContact(e.target.value)}
                        placeholder="+251 912 345 678"
                        className="w-full h-11 px-3.5 rounded-[12px] bg-secondary border border-border text-[14px] text-foreground focus:outline-none focus:border-[#036D3D] dark:focus:border-[#34D399]"
                      />
                    </div>
                  </div>

                  <div>
                    <label className="block text-[12px] font-semibold text-muted-foreground mb-1.5">
                      Topic
                    </label>
                    <select
                      value={topic}
                      onChange={(e) => setTopic(e.target.value)}
                      className="w-full h-11 px-3.5 rounded-[12px] bg-secondary border border-border text-[14px] text-foreground focus:outline-none focus:border-[#036D3D] dark:focus:border-[#34D399]"
                    >
                      <option value="Student Support">Student Support</option>
                      <option value="School Partnership">School Partnership</option>
                      <option value="Content Contribution">Content Contribution</option>
                      <option value="Account & Privacy">Account &amp; Privacy</option>
                    </select>
                  </div>

                  <div>
                    <label className="block text-[12px] font-semibold text-muted-foreground mb-1.5">
                      Message
                    </label>
                    <textarea
                      required
                      rows={4}
                      value={message}
                      onChange={(e) => setMessage(e.target.value)}
                      placeholder="How can we help?"
                      className="w-full p-3.5 rounded-[12px] bg-secondary border border-border text-[14px] text-foreground focus:outline-none focus:border-[#036D3D] dark:focus:border-[#34D399]"
                    />
                  </div>

                  <button
                    type="submit"
                    className="w-full h-11 rounded-full bg-[#036D3D] dark:bg-[#0A874E] hover:bg-[#02532E] dark:hover:bg-[#0C9C5B] text-white text-[14px] font-semibold transition-colors cursor-pointer"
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
