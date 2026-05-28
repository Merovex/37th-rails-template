import { Controller } from "@hotwired/stimulus"

// data-controller="beacon" data-beacon-url-value="/path"
// Sends a navigator.sendBeacon on disconnect (page unload).
export default class extends Controller {
  static values = { url: String, payload: Object }

  disconnect() {
    if (!this.urlValue) return
    const blob = new Blob([JSON.stringify(this.payloadValue || {})], { type: "application/json" })
    navigator.sendBeacon(this.urlValue, blob)
  }
}
