import React from "react";
import { Img, interpolate, staticFile } from "remotion";
import { FLY, flyEase, kf } from "../timeline";

import { FONT } from "../theme";

/**
 * A browser window showing a website, which at `flyAt` shrinks and flies into the menu bar
 * at `toX`, where its icon lands.
 */
export const Browser: React.FC<{
  f: number;
  cx: number;
  cy: number;
  w: number;
  h: number;
  url: string;
  flyAt: number;
  toX: number;
  shot: string; // a capture in public/sites
}> = ({ f, cx, cy, w, h, url, flyAt, toX, shot }) => {
  const dark = true;
  const t = kf(f, [flyAt, flyAt + FLY], [0, 1], flyEase);
  if (t >= 1) return null;
  const x = interpolate(t, [0, 1], [cx, toX]);
  // arc upward a little faster than it travels sideways
  const y = interpolate(Math.pow(t, 0.8), [0, 1], [cy, 18]);
  const s = interpolate(t, [0, 1], [1, 0.02]);
  return (
    <div
      style={{
        position: "absolute",
        left: x - w / 2,
        top: y - h / 2,
        width: w,
        height: h,
        scale: s,
        opacity: kf(f, [flyAt + FLY * 0.7, flyAt + FLY], [1, 0]),
        borderRadius: 12,
        overflow: "hidden",
        background: "#000",
        boxShadow: "0 0 0 1px rgba(255,255,255,.12), 0 30px 80px rgba(0,0,0,.6), 0 8px 20px rgba(0,0,0,.4)",
        fontFamily: FONT,
      }}
    >
      <div
        style={{
          height: 52,
          display: "flex",
          alignItems: "center",
          padding: "0 18px",
          gap: 8,
          background: "#1c1c1e",
          borderBottom: dark ? "1px solid rgba(255,255,255,.06)" : "1px solid rgba(20,8,0,.08)",
        }}
      >
        {["#ff5f57", "#febc2e", "#28c840"].map((c) => (
          <div key={c} style={{ width: 13, height: 13, borderRadius: 7, background: c }} />
        ))}
        <div
          style={{
            margin: "0 auto",
            width: 440,
            height: 32,
            borderRadius: 9,
            background: dark ? "rgba(255,255,255,.08)" : "rgba(20,8,0,.06)",
            display: "flex",
            alignItems: "center",
            justifyContent: "center",
            gap: 7,
            fontSize: 15,
            color: dark ? "rgba(255,255,255,.8)" : "rgba(20,8,0,.75)",
          }}
        >
          <svg width="11" height="13" viewBox="0 0 11 13">
            <rect x="1" y="5.5" width="9" height="7" rx="1.5" fill="currentColor" />
            <path d="M3 5.5V4a2.5 2.5 0 0 1 5 0v1.5" stroke="currentColor" strokeWidth="1.4" fill="none" />
          </svg>
          {url}
        </div>
        <div style={{ width: 55 }} />
      </div>
      <Img src={staticFile(`sites/${shot}`)} style={{ display: "block", width: w, height: h - 52 }} />
    </div>
  );
};

