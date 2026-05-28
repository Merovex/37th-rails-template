module DialogHelper
  def dialog_tag(id, **options, &block)
    options[:data] ||= {}
    options[:data][:controller] = "dialog #{options.dig(:data, :controller)}".strip
    options[:data][:action] = "click->dialog#closeOnOutsideClick keydown.esc->dialog#close"
    tag.dialog(id: id, **options, &block)
  end
end
