import { withPluginApi } from "discourse/lib/plugin-api";

const ASSIGNMENT_FIELDS = [
  "assigned_to_user",
  "assigned_to_group",
  "indirectly_assigned_to",
  "assignment_note",
  "assignment_status",
];

// Discourse Assign omits empty fields. Merging a full response into an
// existing topic would otherwise keep a previous user's assignment.
function completeAssignment(row) {
  for (const key of ASSIGNMENT_FIELDS) {
    row[key] ??= null;
  }
}

function completeSuggestions(result) {
  result.suggested_topics?.forEach(completeAssignment);
  result.related_topics?.forEach(completeAssignment);
}

export default {
  name: "wiblio-assignment-refresh",
  initialize() {
    withPluginApi((api) => {
      const settings = api.container.lookup("service:site-settings");
      if (!settings.zlb_community_enabled || !settings.assign_enabled) {
        return;
      }

      api.registerBehaviorTransformer(
        "topic-update-from-json",
        ({ context: { json }, next }) => {
          if (json.details && !json.view_hidden) {
            completeAssignment(json);
            completeSuggestions(json);
          }
          return next();
        }
      );

      api.registerBehaviorTransformer(
        "post-stream-suggested-topics",
        ({ context: { result }, next }) => {
          completeSuggestions(result);
          return next();
        }
      );

      api.registerValueTransformer(
        "topic-list-topics-from",
        ({ value, context: { result, opts } }) => {
          const rows = result.topic_list[opts?.listKey || "topics"];
          const byId = new Map(rows.map((row) => [row.id, row]));
          for (const topic of value) {
            const row = byId.get(topic.id);
            if (row) {
              for (const key of ASSIGNMENT_FIELDS) {
                if (!(key in row) && topic[key] != null) {
                  topic.set(key, null);
                }
              }
            }
          }
          return value;
        }
      );
    });
  },
};
