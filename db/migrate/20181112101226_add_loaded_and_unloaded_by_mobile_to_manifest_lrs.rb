class AddLoadedAndUnloadedByMobileToManifestLrs < ActiveRecord::Migration
  def up
  	unless column_exists?(:manifest_lrs,:loaded_by_mobile)
  		add_column :manifest_lrs, :loaded_by_mobile,:boolean, :default=>false
  	end
  	unless column_exists?(:manifest_lrs,:unloaded_by_mobile)
  		add_column :manifest_lrs, :unloaded_by_mobile,:boolean, :default=>false
  	end
  end
  def down
  	if column_exists?(:manifest_lrs,:loaded_by_mobile)
  		remove_column :manifest_lrs, :loaded_by_mobile
  	end
  	if column_exists?(:manifest_lrs,:unloaded_by_mobile)
  		remove_column :manifest_lrs, :unloaded_by_mobile
  	end
  end
end
