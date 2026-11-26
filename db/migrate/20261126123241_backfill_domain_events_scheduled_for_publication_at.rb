class BackfillDomainEventsScheduledForPublicationAt < ActiveRecord::Migration[8.1]
  def up
    execute <<~SQL
      UPDATE domain_events
      SET metadata = metadata || jsonb_build_object(
        'scheduled_for_publication_at', metadata -> 'scheduled_publication'
      )
      WHERE metadata ? 'scheduled_publication'
        AND NOT metadata ? 'scheduled_for_publication_at'
    SQL
  end

  def down; end
end
