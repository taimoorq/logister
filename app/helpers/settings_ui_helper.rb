# frozen_string_literal: true

# The shared pieces of the settings screens: the frame with its navigation,
# groups of rows, controls that save at once, the Unsaved changes bar, the task
# screens, the removal dialog, the finish screen and the one-sentence banner.
# Each helper renders a partial under app/views/shared/settings.
module SettingsUiHelper
  # Line glyphs the icon sprite does not carry. Each is drawn on a 24 by 24 grid.
  GLYPHS = {
    chevron: [ [ :path, { d: "M9 6l6 6-6 6" } ] ],
    back: [ [ :path, { d: "M15 6l-6 6 6 6" } ] ],
    check: [ [ :path, { d: "M5 12.5l4.5 4.5L19 7.5" } ] ],
    close: [ [ :path, { d: "M6 6l12 12M18 6L6 18" } ] ],
    lock: [ [ :rect, { x: 5, y: 11, width: 14, height: 9, rx: 2 } ], [ :path, { d: "M8 11V8a4 4 0 0 1 8 0v3" } ] ],
    info: [ [ :circle, { cx: 12, cy: 12, r: 8.5 } ], [ :path, { d: "M12 11v5M12 8h.01" } ] ],
    alert: [ [ :path, { d: "M12 4l9 15H3l9-15z" } ], [ :path, { d: "M12 10v4M12 16.5h.01" } ] ]
  }.freeze

  # What a removal dialog can say, in the order it says it.
  FACT_LABELS = { stops: "Stops", deleted: "Deleted", changes: "Changes", stays: "Stays" }.freeze

  BANNER_GLYPHS = { success: :check, info: :info, warning: :alert, danger: :alert }.freeze

  def settings_glyph(name, size: 16, stroke: 1.8, css: nil)
    shapes = GLYPHS.fetch(name.to_sym).map { |element, attributes| tag.public_send(element, **attributes) }

    tag.svg(safe_join(shapes),
            class: class_names("st-glyph", css),
            width: size,
            height: size,
            viewBox: "0 0 24 24",
            fill: "none",
            stroke: "currentColor",
            "stroke-width": stroke,
            "stroke-linecap": "round",
            "stroke-linejoin": "round",
            focusable: false,
            aria: { hidden: true })
  end

  # --- Frame -----------------------------------------------------------------

  # A settings page: the side navigation on a wide screen, then the page's
  # heading and content. On a phone the navigation is not drawn (the overview's
  # rows are the navigation) and every other page gets a link back to it. An area
  # that is one page passes no navigation and gets a single centred column.
  def settings_frame(title:, navigation: nil, lead: nil, badge: nil, action: nil, crumbs: nil, &block)
    render layout: "shared/settings/frame",
           locals: { navigation: navigation, title: title, lead: lead, badge: badge, action: action, crumbs: crumbs || navigation&.crumbs || [] },
           &block
  end

  def settings_nav_link(item, current:)
    link_to item.path, class: "st-nav-link", aria: { current: ("page" if current) } do
      safe_join([
        (tag.span(app_icon(item.icon, css: "h-4 w-4"), class: "st-nav-icon") if item.icon),
        tag.span(item.label, class: "st-nav-label"),
        (tag.span(tag.span(", needs a look", class: "sr-only"), class: "st-nav-attention") if item.attention)
      ].compact)
    end
  end

  # The overview's one recommended step. The block is its button.
  def settings_next_step(title:, text: nil, kicker: "Next step", &block)
    render "shared/settings/next_step", title: title, text: text, kicker: kicker, action: capture(&block)
  end

  def settings_pill(label, tone: :neutral)
    tag.span(class: "st-pill st-pill-#{tone}") do
      safe_join([ tag.span("", class: "st-pill-dot", aria: { hidden: true }), label ])
    end
  end

  # --- Rows and groups -------------------------------------------------------

  # A titled list of rows. action sits beside the title; note sits under the list.
  def settings_group(title = nil, action: nil, note: nil, id: nil, &block)
    render layout: "shared/settings/group", locals: { title: title, action: action, note: note, id: id }, &block
  end

  # One setting. It shows its current value; with href it opens a page and gets
  # a chevron; the block is its trailing control. A row whose control saves at
  # once needs an id, which also names the place its "Saved" appears.
  #
  # A row that links cannot hold a control someone can press: give it href or an
  # interactive block, not both.
  def settings_row(title, sub: nil, value: nil, href: nil, icon: nil, avatar: nil, danger: false, locked: false, mono: false, id: nil, data: {}, &block)
    render "shared/settings/row",
           title: title, sub: sub, value: value, href: href, icon: icon, avatar: avatar,
           danger: danger, locked: locked, mono: mono, id: id, data: data,
           control: (capture(&block) if block)
  end

  # Marks a value the deploy's environment sets, which nobody can change here.
  def settings_lock_tag(label = "Environment")
    tag.span(class: "st-lock", title: "Your deploy's environment controls this setting. You change it there.") do
      safe_join([
        settings_glyph(:lock, size: 12, stroke: 2.2),
        tag.span(label),
        tag.span(" controls this setting", class: "sr-only")
      ])
    end
  end

  # --- Save at once ----------------------------------------------------------

  # The id of the place in a row where "Saved" appears.
  def settings_status_id(row_id)
    "#{row_id}_status"
  end

  # The Turbo Stream that confirms a switch or a list choice in its row.
  def settings_saved_stream(row_id, message = "Saved")
    turbo_stream.update(settings_status_id(row_id), partial: "shared/settings/saved", locals: { message: message, tone: :saved })
  end

  # The same place, when the change was refused. Say what to do next.
  def settings_not_saved_stream(row_id, message)
    turbo_stream.update(settings_status_id(row_id), partial: "shared/settings/saved", locals: { message: message, tone: :failed })
  end

  # A switch that saves when it is flipped. row is the id of the row it sits in.
  def settings_switch(url:, name:, checked:, row:, label: nil, method: :patch, on_value: "1", off_value: "0", disabled: false)
    render "shared/settings/switch",
           url: url, name: name, checked: checked, row: row, label: label,
           method: method, on_value: on_value, off_value: off_value, disabled: disabled
  end

  # A list choice that saves when it changes. options are what options_for_select takes.
  def settings_choice(url:, name:, options:, selected:, row:, label: nil, method: :patch, disabled: false)
    render "shared/settings/choice",
           url: url, name: name, options: options, selected: selected, row: row, label: label,
           method: method, disabled: disabled
  end

  def settings_autosave_data(row_id)
    {
      controller: "autosave",
      action: "change->autosave#save turbo:submit-start->autosave#begin turbo:submit-end->autosave#finish",
      autosave_status_value: settings_status_id(row_id)
    }
  end

  # --- Drafts ----------------------------------------------------------------

  # Data attributes for a form whose typed fields are a draft: it shows the
  # Unsaved changes bar and asks before the page is left. Pass dirty: true when
  # a refused save has re-rendered the form, so the draft still counts as unsaved.
  # A task that keeps what its earlier steps typed passes dirty: true with its own
  # address as within: moving between its steps then asks nothing, leaving it does.
  def settings_draft_data(dirty: false, within: nil)
    {
      controller: "draft",
      action: [
        "input->draft#changed",
        "change->draft#changed",
        "submit->draft#saving",
        "turbo:submit-end->draft#submitted",
        "turbo:before-visit@document->draft#leaving",
        "beforeunload@window->draft#unloading"
      ].join(" "),
      draft_dirty_value: dirty,
      draft_within_value: within
    }.compact
  end

  # The bar itself, placed inside the draft's form. discard_path is the page's
  # own address: Discard goes back to what is saved.
  def settings_draft_bar(discard_path:, dirty: false, save: "Save changes", summary: nil)
    render "shared/settings/draft_bar", discard_path: discard_path, dirty: dirty, save: save, summary: summary
  end

  # The question a draft asks before the page is left. Without it the draft
  # falls back to the browser's own confirm.
  def settings_leave_dialog(id: "settings_leave_dialog", title: "Leave without saving?", text: "What you typed on this page has not been saved.", confirm: "Leave without saving", cancel: "Keep editing")
    settings_dialog(id: id, title: title, confirm: confirm, cancel: cancel, data: { draft_target: "leaveDialog" }) do
      tag.p(text, class: "st-dialog-text")
    end
  end

  # What is wrong with one field, placed right under it. Say what was not saved
  # and what to do. Point the field at it with aria-describedby and mark the
  # field aria-invalid. focus: true moves keyboard focus here when the page
  # appears; use it for the first error only. Renders nothing without a message.
  def settings_field_error(id, message, focus: false)
    return if message.blank?

    tag.span(message, class: "st-field-error", id: id, role: "alert", tabindex: (-1 if focus), data: ({ landing_target: "message" } if focus))
  end

  # --- Dialog ----------------------------------------------------------------

  # A removal's dialog. facts are [kind, sentence] pairs (or a hash) with kinds
  # from FACT_LABELS; phrase is the text someone must type before the confirm
  # button works. The block adds content between the facts and the buttons.
  def settings_dialog(id:, title:, confirm:, cancel:, facts: [], phrase: nil, phrase_label: nil, tone: :danger, data: {}, &block)
    render "shared/settings/dialog",
           id: id, title: title, confirm: confirm, cancel: cancel,
           facts: facts.to_a, phrase: phrase, phrase_label: phrase_label, tone: tone, data: data,
           body: (capture(&block) if block)
  end

  # Form data that sends a submit through a dialog, in place of turbo_confirm
  # alone. message is what the browser's confirm asks if the dialog cannot open.
  def settings_confirm_data(dialog_id, message)
    { turbo_confirm: message, confirm_dialog: dialog_id }
  end

  # --- Banner ----------------------------------------------------------------

  # One sentence of what happened, then what happens next. The block is the
  # button that fixes it, when there is one. focus: true moves keyboard focus to
  # the banner when it appears, for a step or a save that was refused.
  def settings_banner(title, detail = nil, tone: :success, focus: false, id: nil, &block)
    render "shared/settings/banner",
           title: title, detail: detail, tone: tone.to_sym, focus: focus, id: id,
           action: (capture(&block) if block)
  end

  # --- Tasks -----------------------------------------------------------------

  def settings_stepper(frame)
    render "shared/settings/stepper", frame: frame
  end

  # One step of a task: its heading, what the block holds, and notes beside it.
  # aside is a list of [title, text] pairs.
  def settings_task_step(title:, lead: nil, aside: [], &block)
    render layout: "shared/settings/task_step", locals: { title: title, lead: lead, aside: aside }, &block
  end

  # A step's footer. primary is the label of the submit button (name it for what
  # it does), or pass a block for a different control. back and cancel are
  # [label, path] pairs; back names the step it returns to.
  def settings_task_footer(primary: nil, back: nil, cancel: nil, hint: nil, form: nil, &block)
    render "shared/settings/task_footer",
           primary: primary, back: back, cancel: cancel, hint: hint, form: form,
           control: (capture(&block) if block)
  end

  # The last screen of a task. changed and next_steps are lists of sentences;
  # primary and secondary are [label, path] pairs.
  def settings_finish(title:, primary:, lead: nil, changed: [], next_steps: [], secondary: nil)
    render "shared/settings/finish",
           title: title, lead: lead, changed: changed, next_steps: next_steps, primary: primary, secondary: secondary
  end
end
