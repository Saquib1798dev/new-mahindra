class ChangeColumnSizeForAdditionalRefConfig < ActiveRecord::Migration
  def up
    change_column :additional_ref_configs, :name, :string, :limit => 50 if column_exists?(:additional_ref_configs, :name)
  end

  def down
    # Not much advantage in reverting back this change. 
    #change_column :additional_ref_configs, :name, :string, :limit => 20
  end
end
