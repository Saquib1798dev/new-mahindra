class AddSavedSearchCount < ActiveRecord::Migration
  def up
  	unless column_exists?(:saved_searches, :search_count)
  		add_column :saved_searches, :search_count, :integer
  	end
    unless column_exists?(:saved_searches, :count_recorded_at)
      add_column :saved_searches, :count_recorded_at, :timestamp,:default => Time.now
    end
  end

  def down
  	if column_exists?(:saved_searches, :search_count)
  		remove_column :saved_searches, :search_count
  	end
    unless column_exists?(:saved_searches, :count_recorded_at)
      remove_column :saved_searches, :count_recorded_at, :timestamp
    end
  end
end
