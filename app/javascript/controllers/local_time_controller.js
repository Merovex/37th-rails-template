import { Controller } from "@hotwired/stimulus"

// data-controller="local-time" on a <time datetime="...">
// Converts UTC datetime to the user's locale and timezone.
export default class extends Controller {
  connect() {
    this.convert()
    document.addEventListener("turbo:morph", this.convert)
  }

  disconnect() {
    document.removeEventListener("turbo:morph", this.convert)
  }

  convert = () => {
    this.element.querySelectorAll("time[datetime]").forEach(node => this.rewrite(node))
    if (this.element.tagName === "TIME") this.rewrite(this.element)
  }

  rewrite(node) {
    const iso = node.getAttribute("datetime")
    if (!iso) return
    const date = new Date(iso)
    node.textContent = date.toLocaleString(undefined, {
      dateStyle: "medium",
      timeStyle: "short"
    })
  }
}
