require Rails.root.join("db/migrate/20261126123241_backfill_domain_events_scheduled_for_publication_at")

RSpec.describe BackfillDomainEventsScheduledForPublicationAt do
  let(:document) { create(:document, block_type: "pension") }
  let(:scheduled_at) { "2030-01-02T09:30:00.000Z" }

  def create_event(metadata)
    create(:domain_event, document:, name: "edition.state_transition.succeeded", metadata:)
  end

  def migrate_up
    ActiveRecord::Migration.suppress_messages { described_class.new.up }
  end

  it "copies the legacy scheduled_publication key to scheduled_for_publication_at" do
    event = create_event("new_state" => "scheduled", "scheduled_publication" => scheduled_at)

    migrate_up

    expect(event.reload.metadata).to eq(
      "new_state" => "scheduled",
      "scheduled_publication" => scheduled_at,
      "scheduled_for_publication_at" => scheduled_at,
    )
  end

  it "never overwrites an existing scheduled_for_publication_at key" do
    event = create_event(
      "scheduled_publication" => scheduled_at,
      "scheduled_for_publication_at" => "2031-01-01T00:00:00.000Z",
    )

    migrate_up

    expect(event.reload.metadata["scheduled_for_publication_at"]).to eq("2031-01-01T00:00:00.000Z")
  end

  it "leaves events without the legacy key untouched" do
    event = create_event("new_state" => "draft_complete")

    migrate_up

    expect(event.reload.metadata).to eq("new_state" => "draft_complete")
  end

  it "is safe to run more than once" do
    event = create_event("scheduled_publication" => scheduled_at)

    2.times { migrate_up }

    expect(event.reload.metadata).to eq(
      "scheduled_publication" => scheduled_at,
      "scheduled_for_publication_at" => scheduled_at,
    )
  end
end
