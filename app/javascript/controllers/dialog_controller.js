import { Controller } from "@hotwired/stimulus"

// data-controller="dialog"
// data-action="click->dialog#closeOnOutsideClick keydown.esc->dialog#close"
export default class extends Controller {
  open() {
    this.element.showModal()
  }

  close() {
    this.element.close()
  }

  closeOnOutsideClick(event) {
    if (event.target === this.element) this.close()
  }
}
