// Serves site/. The app was called Perch until 2026-12-18: old links on perch.madebymanish.com
// move permanently to the same path on bartab.madebymanish.com.
export default {
  fetch(request, env) {
    const url = new URL(request.url);
    if (url.hostname === "perch.madebymanish.com") {
      url.hostname = "bartab.madebymanish.com";
      url.pathname = url.pathname.replace(/^\/Perch\.zip$/, "/Bartab.zip");
      return Response.redirect(url.toString(), 301);
    }
    return env.ASSETS.fetch(request);
  },
};
