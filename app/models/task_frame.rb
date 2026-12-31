# frozen_string_literal: true

# What the task layout shows around a task: its name, the one way out, where it
# sits, and its steps. A task takes the full width and hides the settings
# navigation, so Exit, Back and the step's own button are the only ways to leave.
class TaskFrame
  Step = Data.define(:key, :label, :note)

  FINISHED = :finished

  attr_reader :title, :exit_to, :exit_path, :crumbs, :steps, :current

  def self.step(key, label, note: nil)
    Step.new(key: key.to_sym, label: label, note: note)
  end

  # exit_to names the page Exit returns to ("API keys"). crumbs are the pages
  # above the task as [label, path] pairs; the task's own title ends the trail.
  # current is a step's key, or TaskFrame::FINISHED once every step is done.
  def initialize(title:, exit_to:, exit_path:, crumbs: [], steps: [], current: nil)
    @title = title
    @exit_to = exit_to
    @exit_path = exit_path
    @crumbs = crumbs
    @steps = steps
    @current = (current || steps.first&.key)&.to_sym
  end

  def stepped?
    steps.size > 1
  end

  def finished?
    current == FINISHED
  end

  def total
    steps.size
  end

  def current_step
    steps.find { |step| step.key == current }
  end

  # 1-based place of the open step. A finished task stands on its last step.
  def position
    return total if finished?

    (steps.index { |step| step.key == current } || 0) + 1
  end

  def percent
    total.zero? ? 0 : (position * 100.0 / total).round
  end

  def state_of(step)
    return :done if finished?

    place = steps.index(step) + 1
    if place < position
      :done
    elsif place == position
      :current
    else
      :upcoming
    end
  end

  def progress_label
    finished? ? "All #{total} steps done" : "Step #{position} of #{total}"
  end
end
