class ChangeCleanPodDefaultToNil < ActiveRecord::Migration
  def up
  	change_column :pods , :clean_pod , :boolean ,default: nil
  end

  def down
  end
end
