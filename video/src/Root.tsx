import { Composition } from "remotion";
import { Launch } from "./Launch";
import { FPS, T } from "./timeline";

export const RemotionRoot: React.FC = () => (
  <Composition id="Launch" component={Launch} durationInFrames={T.total} fps={FPS} width={1920} height={1080} />
);
