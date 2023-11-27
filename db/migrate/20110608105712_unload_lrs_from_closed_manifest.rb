class UnloadLrsFromClosedManifest < ActiveRecord::Migration
  def self.up
    condition = "status = ? and exists(select '1' from manifest_lrs where manifest_id = manifests.id and status <> ?)"
    cond_array = [condition, 'closed', 'unloaded']

    Manifest.find(:all, :conditions => cond_array, :include => [{:manifest_lrs => :lr}]).each do |m|
      m.manifest_lrs.each{ |mlr|
          mlr.unload!(mlr.lr.try(:delivered_at)) unless mlr.unloaded?
      }
    end
  end

  def self.down
  end
end
