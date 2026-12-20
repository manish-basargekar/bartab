import React from "react";
import { BAR_H, CHAT_PANEL, ICON, MUSIC_PANEL, T, kf, landing, out, presence } from "../timeline";
import { Battery, ChatIcon, GlobeIcon, Pointer, RingIcon, Wifi } from "./Icons";
import { Popover } from "./Panels";
import { Browser } from "./Browser";
import { C, FONT } from "../theme";


/** Dark wallpaper: soft graphite dunes. */
const Wallpaper: React.FC<{ f: number }> = ({ f }) => {
  const drift = f * 0.15;
  return (
    <div style={{ position: "absolute", inset: 0, background: "linear-gradient(160deg, #262626 0%, #121212 50%, #050505 100%)", overflow: "hidden" }}>
      <svg width="1920" height="1080" viewBox="0 0 1920 1080" style={{ position: "absolute", inset: 0 }}>
        <defs>
          <linearGradient id="d1" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stopColor="#3a3a3a" /><stop offset="1" stopColor="#161616" /></linearGradient>
          <linearGradient id="d2" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stopColor="#262626" /><stop offset="1" stopColor="#0e0e0e" /></linearGradient>
          <linearGradient id="d3" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stopColor="#181818" /><stop offset="1" stopColor="#050505" /></linearGradient>
        </defs>
        <path d={`M0 ${520 + drift * 0.2} C 420 380, 820 640, 1280 470 S 1800 360, 1920 420 V1080 H0 Z`} fill="url(#d1)" opacity="0.75" />
        <path d={`M0 700 C 360 560, 760 820, 1180 660 S 1700 540, 1920 ${620 - drift * 0.2} V1080 H0 Z`} fill="url(#d2)" opacity="0.9" />
        <path d="M0 880 C 480 760, 900 980, 1400 840 S 1820 800, 1920 830 V1080 H0 Z" fill="url(#d3)" />
      </svg>
    </div>
  );
};

/** A menu bar item: the highlight macOS draws when it's pressed or open, plus its landing pop. */
const BarItem: React.FC<{ x: number; on: number; press: number; land: number; children: React.ReactNode }> = ({ x, on, press, land, children }) => (
  <div style={{ position: "absolute", left: x - 18, top: 4, width: 36, height: BAR_H - 8, display: "grid", placeItems: "center" }}>
    <div style={{ position: "absolute", inset: 0, borderRadius: 7, background: "rgba(255,255,255,.2)", opacity: on }} />
    <div style={{ scale: land * (1 - press * 0.12), opacity: Math.min(1, land * 2) }}>{children}</div>
  </div>
);

const pressAt = (f: number, at: number) => kf(f, [at - 2, at, at + 5], [0, 1, 0], out);

/** The cursor's path: it walks in once the windows are in the menu bar, types into ChatGPT, sends, then opens music. */
const cursor = (f: number) => {
  const box = { x: 1430, y: 356 }; // ChatGPT's composer in its panel
  const send = { x: 1700, y: 356 };
  const frames = [150, 186, 196, 228, 250, 258, 268, 294, 304, 340, T.outro];
  const x = kf(f, frames, [ICON.chat + 170, ICON.chat, ICON.chat, box.x, send.x, send.x, send.x, ICON.music, ICON.music, ICON.music + 30, ICON.music + 30]);
  const y = kf(f, frames, [170, 20, 20, box.y, send.y, send.y, send.y, 20, 20, 300, 300]);
  const press = Math.max(pressAt(f, T.clickChat), pressAt(f, 232), pressAt(f, T.send), pressAt(f, T.clickMusic));
  const shown = Math.min(kf(f, [150, 160], [0, 1]), kf(f, [T.outro - 10, T.outro], [1, 0]));
  return { x, y, press, shown };
};

/** The whole Mac screen in world space: wallpaper, browser windows, menu bar, panels, cursor. */
export const MacScreen: React.FC<{ f: number }> = ({ f }) => {
  const chat = presence(f, T.chatOpen, T.clickMusic);
  const music = presence(f, T.musicOpen);
  const chatShot = f >= T.send ? "panel-chat-3.png" : f >= T.key2 ? "panel-chat-2.png" : f >= T.key1 ? "panel-chat-1.png" : "panel-chat-0.png";
  const c = cursor(f);
  const near = (at: number) => (Math.abs(f - at) < 8 ? c.press : 0);
  return (
    <div
      style={{
        position: "absolute",
        left: 0,
        top: 0,
        width: 1920,
        height: 1080,
        borderRadius: 18,
        overflow: "hidden",
        boxShadow: "0 0 0 22px #050505, 0 0 0 24px #2e2e2e, 0 60px 160px rgba(0,0,0,.8)",
        fontFamily: FONT,
      }}
    >
      <Wallpaper f={f} />

      {/* Act 1: three websites open in a browser, back to front */}
      <Browser f={f} cx={800} cy={400} w={1060} h={640} url="music.youtube.com" flyAt={T.flyMusic} toX={ICON.music} shot="wide-music.png" />
      <Browser f={f} cx={940} cy={470} w={1060} h={640} url="chatgpt.com" flyAt={T.flyChat} toX={ICON.chat} shot="wide-chat.png" />
      <Browser f={f} cx={1080} cy={540} w={1060} h={640} url="en.wikipedia.org" flyAt={T.flyWiki} toX={ICON.wiki} shot="wide-wiki.png" />

      {/* menu bar */}
      <div style={{ position: "absolute", left: 0, right: 0, top: 0, height: BAR_H, background: "rgba(255,255,255,.07)", borderBottom: `1px solid ${C.line}` }}>
        <div style={{ position: "absolute", left: 22, top: 0, height: BAR_H, display: "flex", alignItems: "center", gap: 26, fontSize: 15, color: C.ink }}>
          <b>Browser</b>
          <span>File</span>
          <span>Edit</span>
          <span>View</span>
          <span>Window</span>
        </div>
        <BarItem x={ICON.music} land={landing(f, T.flyMusic)} on={Math.max(music, near(T.clickMusic))} press={near(T.clickMusic)}>
          <RingIcon playing={false} />
        </BarItem>
        <BarItem x={ICON.chat} land={landing(f, T.flyChat)} on={Math.max(chat, near(T.clickChat))} press={near(T.clickChat)}>
          <ChatIcon />
        </BarItem>
        <BarItem x={ICON.wiki} land={landing(f, T.flyWiki)} on={0} press={0}>
          <GlobeIcon />
        </BarItem>
        <div style={{ position: "absolute", left: 1624, top: 11 }}><Battery /></div>
        <div style={{ position: "absolute", left: 1674, top: 10 }}><Wifi /></div>
        <div style={{ position: "absolute", right: 22, top: 0, height: BAR_H, display: "flex", alignItems: "center", fontSize: 15, fontWeight: 500, color: C.ink, fontVariantNumeric: "tabular-nums" }}>
          Fri 18 Dec&nbsp;&nbsp;9:41
        </div>
      </div>

      {chat > 0 && (
        <Popover x={ICON.chat} top={CHAT_PANEL.top} w={CHAT_PANEL.w} h={CHAT_PANEL.h} t={chat} shot={chatShot} />
      )}
      {music > 0 && (
        <Popover x={ICON.music} top={MUSIC_PANEL.top} w={MUSIC_PANEL.w} h={MUSIC_PANEL.h} t={music} shot="panel-music.png" />
      )}

      {c.shown > 0 && (
        <div style={{ position: "absolute", left: c.x - 2, top: c.y - 2, scale: 1 - c.press * 0.12, transformOrigin: "2px 2px", opacity: c.shown }}>
          <Pointer />
        </div>
      )}
    </div>
  );
};
