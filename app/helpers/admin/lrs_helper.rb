module Admin::LrsHelper
  def setup_lr(lr)
    lr.tap { |lr| 
      lr.number = lr.read_attribute(:number) #Rails6 number fetching from "def number" method so forcely mentioned
      lr.build_lr_contents if lr.lr_contents.blank? }
  end
end
