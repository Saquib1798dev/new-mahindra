filenames = Dir[Rails.root.join('patches/*.rb')]
if filenames.present?
  count = 0
  puts "\n######################################################################"
  puts "### The following patches are being applied"
  filenames.each do |filename|
    count += 1
    puts "#{count}. #{filename}"
    require filename
  end
  puts "######################################################################\n\n"
else
  puts "### Yay! No patches"
end
