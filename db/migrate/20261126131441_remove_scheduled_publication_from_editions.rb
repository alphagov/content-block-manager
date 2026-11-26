class RemoveScheduledPublicationFromEditions < ActiveRecord::Migration[8.1]
  def change
    remove_column :editions, :scheduled_publication, :datetime
  end
end
