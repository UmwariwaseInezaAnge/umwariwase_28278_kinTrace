import React, { useState, useEffect, useRef } from 'react';
import { useLocation } from 'react-router-dom';
import { Sparkles, X, Send, ShieldAlert, Bot, User, Minimize2 } from 'lucide-react';
import { apiFetch } from '../lib/api';

const PAGE_PROMPTS = {
  '/': [
    'How does FIND SOMEONE verify my relationship?',
    'What do GRANTED, DENIED, and AMBIGUOUS mean?',
    'What should I bring to claim a loved one at a facility?',
  ],
  '/admin': [
    'Why does SP_REGISTER_DECEASED require at least 3 relatives?',
    'How does SP_MARK_CLAIMED cancel pending notifications?',
    'Why are employee edits blocked on weekdays and holidays?',
  ],
  '/audit': [
    'How does PRAGMA AUTONOMOUS_TRANSACTION preserve DENIED logs?',
    'How does SP_SEARCH_AUDIT prevent SQL injection?',
    'Summarize our current audit activity and RBAC roles.',
  ],
  '/analytics': [
    'Explain the 5 Oracle window functions in this dashboard.',
    'How should staff prioritize facilities using RANK vs DENSE_RANK?',
    'What does NTILE(4) tell forensic teams about age groups?',
  ],
  default: [
    'Explain how KinTrace protects sensitive family records.',
    'How does the 24-hour automatic notification engine work?',
    'Summarize KinTrace Phases 0 through VI.',
  ],
};

export default function GeminiAssistant() {
  const location = useLocation();
  const [open, setOpen] = useState(false);
  const [status, setStatus] = useState({ configured: false, mode: 'guided-fallback', model: 'gemini-2.5-flash' });
  const [input, setInput] = useState('');
  const [sending, setSending] = useState(false);
  const [messages, setMessages] = useState([
    {
      role: 'assistant',
      content:
        'Welcome to **KinTrace AI Assistant** (powered by Google Gemini). I can explain how KinTrace works, guide visitors through **FIND SOMEONE**, or help authorized staff interpret Oracle analytics & audit reports. For privacy, I never bypass identity verification or reveal private records.',
    },
  ]);
  const endRef = useRef(null);

  useEffect(() => {
    apiFetch('/api/ai/status')
      .then((res) => setStatus(res))
      .catch(() => {});
  }, []);

  useEffect(() => {
    endRef.current?.scrollIntoView({ behavior: 'smooth' });
  }, [messages, open]);

  const prompts = PAGE_PROMPTS[location.pathname] || PAGE_PROMPTS.default;

  const sendMessage = async (textToSend) => {
    const text = (textToSend ?? input).trim();
    if (!text || sending) return;

    const nextMessages = [...messages, { role: 'user', content: text }];
    setMessages(nextMessages);
    setInput('');
    setSending(true);

    try {
      const res = await apiFetch('/api/ai/chat', {
        method: 'POST',
        body: {
          message: text,
          pageContext: location.pathname,
          history: nextMessages.slice(-6),
        },
      });
      setMessages((prev) => [
        ...prev,
        { role: 'assistant', content: res.reply, mode: res.mode, model: res.model },
      ]);
    } catch (err) {
      setMessages((prev) => [
        ...prev,
        {
          role: 'assistant',
          content: `I couldn't process that request right now: ${err.message}`,
        },
      ]);
    } finally {
      setSending(false);
    }
  };

  if (!open) {
    return (
      <button
        onClick={() => setOpen(true)}
        className="fixed bottom-4 right-4 z-40 flex items-center gap-2 rounded-full bg-gradient-to-r from-purple-700 via-violet-600 to-purple-700 px-4 py-3 text-xs font-bold text-white shadow-xl shadow-purple-700/35 transition hover:scale-105 hover:shadow-purple-700/50"
      >
        <Sparkles className="h-4 w-4 animate-pulse" />
        <span>KinTrace Gemini AI</span>
      </button>
    );
  }

  return (
    <div className="fixed bottom-5 right-5 z-50 flex h-[560px] w-[390px] max-w-[calc(100vw-2rem)] flex-col overflow-hidden rounded-2xl border border-purple-200 bg-white shadow-2xl shadow-purple-950/20">
      {/* Header */}
      <div className="kt-purple-banner flex items-center justify-between px-4 py-3.5 text-white">
        <div className="flex items-center gap-2.5">
          <div className="flex h-9 w-9 items-center justify-center rounded-xl bg-white/15">
            <Sparkles className="h-4 w-4 text-purple-100" />
          </div>
          <div>
            <div className="flex items-center gap-2">
              <span className="font-display text-sm font-bold">KinTrace Gemini AI</span>
              <span className="rounded-full bg-white/20 px-2 py-0.5 text-[10px] font-semibold">
                {status.configured ? status.model : 'Safe Guide Mode'}
              </span>
            </div>
            <p className="text-[11px] text-purple-100/90">Privacy-locked institutional assistant</p>
          </div>
        </div>
        <button
          onClick={() => setOpen(false)}
          className="rounded-lg bg-white/10 p-1.5 text-white transition hover:bg-white/20"
          aria-label="Minimize AI Assistant"
        >
          <Minimize2 className="h-4 w-4" />
        </button>
      </div>

      {/* Privacy Banner */}
      <div className="flex items-center gap-2 border-b border-purple-100 bg-purple-50/90 px-3.5 py-2 text-[11px] font-medium text-purple-900">
        <ShieldAlert className="h-3.5 w-3.5 shrink-0 text-purple-700" />
        <span>Privacy Guard Active: Never bypasses SP_VERIFY_VISITOR or discloses private records.</span>
      </div>

      {/* Messages */}
      <div className="flex-1 space-y-3 overflow-y-auto bg-[#FCFAFF] p-3.5">
        {messages.map((m, idx) => (
          <div
            key={idx}
            className={`flex items-start gap-2 ${m.role === 'user' ? 'flex-row-reverse' : ''}`}
          >
            <div
              className={`flex h-7 w-7 shrink-0 items-center justify-center rounded-lg ${
                m.role === 'user'
                  ? 'bg-purple-700 text-white'
                  : 'bg-purple-100 text-purple-700 border border-purple-200'
              }`}
            >
              {m.role === 'user' ? <User className="h-3.5 w-3.5" /> : <Bot className="h-3.5 w-3.5" />}
            </div>
            <div
              className={`max-w-[82%] whitespace-pre-wrap rounded-2xl px-3.5 py-2.5 text-xs leading-relaxed ${
                m.role === 'user'
                  ? 'rounded-tr-sm bg-purple-700 text-white'
                  : 'rounded-tl-sm border border-purple-100 bg-white text-slate-700 shadow-xs'
              }`}
            >
              {m.content.split(/(\*\*[^*]+\*\*|`[^`]+`)/g).map((part, i) => {
                if (part.startsWith('**') && part.endsWith('**')) {
                  return <strong key={i} className="font-semibold text-purple-950">{part.slice(2, -2)}</strong>;
                }
                if (part.startsWith('`') && part.endsWith('`')) {
                  return (
                    <code key={i} className="rounded bg-purple-100/80 px-1 py-0.5 text-[11px] font-mono text-purple-900">
                      {part.slice(1, -1)}
                    </code>
                  );
                }
                return <span key={i}>{part}</span>;
              })}
            </div>
          </div>
        ))}
        {sending && (
          <div className="flex items-center gap-2 text-xs text-purple-600 pl-9">
            <span className="h-2 w-2 rounded-full bg-purple-600 animate-bounce" />
            <span className="h-2 w-2 rounded-full bg-purple-500 animate-bounce [animation-delay:120ms]" />
            <span className="h-2 w-2 rounded-full bg-purple-400 animate-bounce [animation-delay:240ms]" />
            <span>Thinking...</span>
          </div>
        )}
        <div ref={endRef} />
      </div>

      {/* Quick Prompts */}
      <div className="border-t border-purple-100 bg-white px-3 py-2">
        <div className="flex gap-1.5 overflow-x-auto pb-1">
          {prompts.map((p, idx) => (
            <button
              key={idx}
              onClick={() => sendMessage(p)}
              disabled={sending}
              className="shrink-0 rounded-full border border-purple-200 bg-purple-50/70 px-2.5 py-1 text-[11px] font-medium text-purple-800 transition hover:bg-purple-100"
            >
              {p}
            </button>
          ))}
        </div>

        <form
          onSubmit={(e) => {
            e.preventDefault();
            sendMessage();
          }}
          className="mt-1.5 flex items-center gap-2"
        >
          <input
            type="text"
            value={input}
            onChange={(e) => setInput(e.target.value)}
            placeholder="Ask KinTrace AI about verification, reports, or SQL..."
            className="flex-1 rounded-xl border border-purple-200 bg-purple-50/40 px-3 py-2 text-xs outline-none transition focus:border-purple-600 focus:bg-white"
          />
          <button
            type="submit"
            disabled={sending || !input.trim()}
            className="flex h-9 w-9 items-center justify-center rounded-xl bg-purple-700 text-white transition hover:bg-purple-800 disabled:opacity-40"
            aria-label="Send"
          >
            <Send className="h-4 w-4" />
          </button>
        </form>
      </div>
    </div>
  );
}
