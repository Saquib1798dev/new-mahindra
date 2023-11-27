class UpdateStatusInitialPods < ActiveRecord::Migration
  def up
  	Pod.where(:status => 'intial').each do |p|
      p.status = "initial"
      p.save!
    end
  end

  def down
  end
end
