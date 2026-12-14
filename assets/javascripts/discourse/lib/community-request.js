import { ajax } from "discourse/lib/ajax";

export default function communityRequest(path, payload) {
  return ajax("/zlb-community/" + path + ".json", {
    type: "POST",
    contentType: "application/json",
    data: JSON.stringify(payload),
  });
}
