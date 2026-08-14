import { optionalRequire } from "discourse/lib/utilities";

// TODO: turn this into a version check once there is a new tag on Discourse core
// that includes 629c919eb2801202f513fefa6dd781caeca2f0df
export function optionalRequireEventsModule(path) {
  return (
    optionalRequire(`discourse/plugins/discourse-events/${path}`) ||
    optionalRequire(`discourse/plugins/discourse-calendar/${path}`)
  );
}
