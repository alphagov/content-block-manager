require Rails.root.join("db/migrate/20261126121320_backfill_editions_scheduled_for_publication_at")
require Rails.root.join("db/migrate/20261126123128_resync_editions_scheduled_for_publication_at")

[
  BackfillEditionsScheduledForPublicationAt,
  ResyncEditionsScheduledForPublicationAt,
].each do |migration|
  RSpec.describe migration do
    let(:document) { create(:document, block_type: "pension") }
    let(:time) { Time.zone.local(2030, 1, 2, 9, 30) }

    def create_edition(scheduled_publication:, scheduled_for_publication_at:)
      create(:edition, document:).tap do |edition|
        Edition.where(id: edition.id).update_all(scheduled_publication:, scheduled_for_publication_at:)
      end
    end

    def migrate_up
      ActiveRecord::Migration.suppress_messages { described_class.new.up }
    end

    it "copies scheduled_publication to scheduled_for_publication_at when they differ" do
      missing = create_edition(scheduled_publication: time, scheduled_for_publication_at: nil)
      stale = create_edition(scheduled_publication: time, scheduled_for_publication_at: time - 1.day)
      cleared = create_edition(scheduled_publication: nil, scheduled_for_publication_at: time)

      migrate_up

      expect(missing.reload.scheduled_for_publication_at).to eq(time)
      expect(stale.reload.scheduled_for_publication_at).to eq(time)
      expect(cleared.reload.scheduled_for_publication_at).to be_nil
    end

    it "leaves editions that are already in sync untouched" do
      edition = create_edition(scheduled_publication: time, scheduled_for_publication_at: time)

      expect { migrate_up }.not_to(change { edition.reload.updated_at })
    end

    it "is safe to run more than once" do
      edition = create_edition(scheduled_publication: time, scheduled_for_publication_at: nil)

      2.times { migrate_up }

      expect(edition.reload.scheduled_for_publication_at).to eq(time)
    end
  end
end
