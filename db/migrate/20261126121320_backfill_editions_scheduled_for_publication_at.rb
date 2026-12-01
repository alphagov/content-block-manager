class BackfillEditionsScheduledForPublicationAt < ActiveRecord::Migration[8.1]
  def up
    execute <<~SQL
      UPDATE editions
      SET scheduled_for_publication_at = scheduled_publication
      WHERE scheduled_for_publication_at IS DISTINCT FROM scheduled_publication
    SQL
  end

  def down; end
end
