class AddDefaultValueCleanPodPods < ActiveRecord::Migration
  def change
  	change_column :pods , :clean_pod , :boolean ,default: true
  end

end
