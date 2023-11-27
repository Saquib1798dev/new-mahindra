class AddStageToEvents < ActiveRecord::Migration
  def self.up
    add_column :events, :stage, :integer
  end

  def self.down
    remove_column :events, :stage
  end
end
