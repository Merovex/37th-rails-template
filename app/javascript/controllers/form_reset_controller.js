import { Controller } from "@hotwired/stimulus"

// data-controller="form-reset"
// data-action="turbo:submit-end->form-reset#reset"
export default class extends Controller {
  reset(event) {
    if (event.detail.success) this.element.reset()
  }
}
