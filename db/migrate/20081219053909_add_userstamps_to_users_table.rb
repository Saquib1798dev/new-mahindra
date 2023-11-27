class AddUserstampsToUsersTable < ActiveRecord::Migration
  def self.up
    change_table(:users) do |t|
      t.integer :creator_id, :updater_id
    end
  end

  def self.down
    change_table(:users) do |t|
      t.remove :creator_id, :updater_id
    end
  end
end
