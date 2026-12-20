import React from "react";

const INK = "#FAFAFA";

/** Bartab's drawn music icon: a ring with a play triangle, filled while playing. */
export const RingIcon: React.FC<{ playing: boolean; size?: number }> = ({ playing, size = 20 }) => (
  <svg width={size} height={size} viewBox="0 0 20 20">
    {playing ? (
      <>
        <circle cx="10" cy="10" r="9" fill={INK} />
        <path d="M8 6.2 L14 10 L8 13.8 Z" fill="#0A0A0A" />
      </>
    ) : (
      <>
        <circle cx="10" cy="10" r="8.1" fill="none" stroke={INK} strokeWidth="1.8" />
        <path d="M8 6.2 L14 10 L8 13.8 Z" fill={INK} />
      </>
    )}
  </svg>
);

const stroke = { fill: "none", stroke: INK, strokeWidth: 1.7, strokeLinecap: "round", strokeLinejoin: "round" } as const;

export const ChatIcon: React.FC<{ size?: number }> = ({ size = 20 }) => (
  <svg width={size} height={size} viewBox="0 0 20 20">
    <path d="M4 4.5h12a1.5 1.5 0 0 1 1.5 1.5v7a1.5 1.5 0 0 1-1.5 1.5H9l-4 3v-3H4A1.5 1.5 0 0 1 2.5 13V6A1.5 1.5 0 0 1 4 4.5z" {...stroke} />
  </svg>
);

/** SF Symbols "globe", drawn: what Bartab uses for a custom site. */
export const GlobeIcon: React.FC<{ size?: number }> = ({ size = 20 }) => (
  <svg width={size} height={size} viewBox="0 0 20 20">
    <circle cx="10" cy="10" r="7.6" {...stroke} />
    <ellipse cx="10" cy="10" rx="3.4" ry="7.6" {...stroke} />
    <path d="M2.6 10h14.8M4 6h12M4 14h12" {...stroke} strokeWidth={1.4} />
  </svg>
);

export const MailIcon: React.FC<{ size?: number }> = ({ size = 20 }) => (
  <svg width={size} height={size} viewBox="0 0 20 20">
    <rect x="2.5" y="4.5" width="15" height="11" rx="1.6" {...stroke} />
    <path d="M3 5.5l7 5.5 7-5.5" {...stroke} />
  </svg>
);

export const Battery: React.FC = () => (
  <svg width="28" height="14" viewBox="0 0 28 14">
    <rect x="0.75" y="0.75" width="23.5" height="12.5" rx="3.6" fill="none" stroke={INK} strokeOpacity="0.45" strokeWidth="1.5" />
    <rect x="2.6" y="2.6" width="17" height="8.8" rx="2" fill={INK} />
    <path d="M25.8 4.8v4.4c.9-.3 1.5-1.2 1.5-2.2s-.6-1.9-1.5-2.2z" fill={INK} fillOpacity="0.45" />
  </svg>
);

export const Wifi: React.FC = () => (
  <svg width="20" height="16" viewBox="0 0 20 16">
    <path d="M10 14.6 L7.2 11.6 a4 4 0 0 1 5.6 0 Z" fill={INK} />
    <path d="M3.6 7.8 a9 9 0 0 1 12.8 0" fill="none" stroke={INK} strokeWidth="2" strokeLinecap="round" />
    <path d="M5.8 10 a6 6 0 0 1 8.4 0" fill="none" stroke={INK} strokeWidth="2" strokeLinecap="round" />
    <path d="M1.3 5.4 a12.4 12.4 0 0 1 17.4 0" fill="none" stroke={INK} strokeWidth="2" strokeLinecap="round" />
  </svg>
);

/** The standard arrow pointer, drawn. */
export const Pointer: React.FC = () => (
  <svg width="26" height="34" viewBox="0 0 26 34" style={{ filter: "drop-shadow(0 2px 3px rgba(0,0,0,.35))" }}>
    <path d="M2 2 L2 26 L8.2 20.2 L12.4 29.6 L16.4 27.8 L12.3 18.6 L20.6 18.6 Z" fill="#000" stroke="#fff" strokeWidth="1.8" strokeLinejoin="round" />
  </svg>
);
