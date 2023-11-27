class CorrectSpellingMistakeSupervisorInLrs < ActiveRecord::Migration
  def self.up
    rename_column :lrs, :loading_superviser_id, :loading_supervisor_id
  end

  def self.down
    rename_column :lrs, :loading_supervisor_id, :loading_superviser_id
  end
end
