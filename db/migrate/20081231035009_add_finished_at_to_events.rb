class AddFinishedAtToEvents < ActiveRecord::Migration
  def self.up
    add_column :events, :finished_at, :datetime
  end

  def self.down
    remove_column :events, :finished_at
  end
end
