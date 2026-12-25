module FormFieldsHelper
  # A label, the control from the block, a hint and the error for that field, wired together
  # for screen readers. The block receives the attributes to pass to the control:
  #
  #   <%= form_field f, :sku, "SKU", hint: "Shown on labels" do |attributes| %>
  #     <%= f.text_field :sku, **attributes %>
  #   <% end %>
  def form_field(form, attribute, label, hint: nil, css: nil, &control)
    id = form.field_id(attribute)
    error = form.object.errors.full_messages_for(attribute).first if form.object.respond_to?(:errors)
    described_by = [ ("#{id}_hint" if hint), ("#{id}_error" if error) ].compact.join(" ").presence
    attributes = { class: "input", "aria-describedby": described_by, "aria-invalid": (true if error) }.compact

    tag.div(class: css) do
      safe_join([
        form.label(attribute, label, class: "field-label"),
        capture(attributes, &control),
        (tag.p(hint, id: "#{id}_hint", class: "field-hint") if hint),
        (tag.p(safe_join([ icon("circle-x", size: 18), error ]), id: "#{id}_error", class: "field-error") if error)
      ].compact)
    end
  end
end
