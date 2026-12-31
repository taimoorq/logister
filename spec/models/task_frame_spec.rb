# frozen_string_literal: true

require "rails_helper"

RSpec.describe TaskFrame, type: :model do
  def frame(current: nil, steps: nil)
    described_class.new(
      title: "Connect GitHub",
      exit_to: "Source code",
      exit_path: "/settings/source",
      crumbs: [ [ "Settings", "/settings" ] ],
      steps: steps || [
        described_class.step(:account, "Choose account"),
        described_class.step(:repositories, "Pick repositories", note: "Optional"),
        described_class.step(:review, "Review and connect")
      ],
      current: current
    )
  end

  it "starts on the first step" do
    first = frame

    expect(first.current_step.label).to eq("Choose account")
    expect(first.position).to eq(1)
    expect(first.progress_label).to eq("Step 1 of 3")
    expect(first.percent).to eq(33)
    expect(first).to be_stepped
    expect(first).not_to be_finished
  end

  it "sorts the steps into done, current and upcoming" do
    second = frame(current: "repositories")

    expect(second.steps.map { |step| second.state_of(step) }).to eq(%i[done current upcoming])
    expect(second.progress_label).to eq("Step 2 of 3")
    expect(second.percent).to eq(67)
    expect(second.current_step.note).to eq("Optional")
  end

  it "counts every step as done once the task is finished" do
    finished = frame(current: described_class::FINISHED)

    expect(finished).to be_finished
    expect(finished.steps.map { |step| finished.state_of(step) }).to eq(%i[done done done])
    expect(finished.position).to eq(3)
    expect(finished.percent).to eq(100)
    expect(finished.progress_label).to eq("All 3 steps done")
    expect(finished.current_step).to be_nil
  end

  it "has no stepper for a task of one screen" do
    single = frame(steps: [ described_class.step(:confirm, "Confirm") ])

    expect(single).not_to be_stepped
    expect(frame(steps: [])).not_to be_stepped
    expect(frame(steps: []).percent).to eq(0)
  end
end
