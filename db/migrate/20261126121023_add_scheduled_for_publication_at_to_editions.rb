class AddScheduledForPublicationAtToEditions < ActiveRecord::Migration[8.1]
  def change
    add_column :editions, :scheduled_for_publication_at, :datetime
  end
end
