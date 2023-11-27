class AddBeforeAfterToEvents < ActiveRecord::Migration
  def self.up
    add_column :events, :before_after, :boolean
  end

  def self.down
    remove_column :events, :before_after
  end
end
