class AddNilCountRecordedAt < ActiveRecord::Migration
  def up
  	if column_exists?(:saved_searches,:count_recorded_at)
  		remove_column :saved_searches, :count_recorded_at
  		add_column :saved_searches, :count_recorded_at, :datetime
  	end
  end
end
