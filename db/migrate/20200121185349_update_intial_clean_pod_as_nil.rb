class UpdateIntialCleanPodAsNil < ActiveRecord::Migration
  def up
  	Pod.where(:status => 'initial').each do |p|
      p.clean_pod = nil
      p.save!
    end
  end

  def down
  end
end
