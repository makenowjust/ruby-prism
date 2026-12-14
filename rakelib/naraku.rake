# frozen_string_literal: true

namespace :naraku do
  desc "Copy the sources of Naraku that prism needs from the checkout of Naraku in NARAKU_DIR into naraku/"
  task :sync do
    require "fileutils"

    source = ENV.fetch("NARAKU_DIR") { abort "NARAKU_DIR must name a checkout of Naraku" }
    source = File.expand_path(source)
    target = File.expand_path("../naraku", __dir__)

    sources_mk = File.read(File.join(source, "prism_sources.mk"))
    lists = sources_mk.gsub(/\\\n/, " ").scan(/^(\w+)[ \t]*=(.*)$/).to_h
    sources = lists.fetch_values("NARAKU_PRISM_BUILD_SOURCES", "NARAKU_PRISM_MINIMAL_BUILD_SOURCES").flat_map(&:split).uniq

    # The headers that the sources include under any condition, except those
    # that are not in Naraku, such as naraku_xallocator.h of prism.
    files = ["LICENSE", "COPYRIGHT", "prism_sources.mk", "include/naraku_prism.h", *sources]
    queue = files.grep(/\.[ch]\z/)

    until queue.empty?
      path = queue.shift

      File.read(File.join(source, path)).scan(/^[ \t]*#[ \t]*include[ \t]*[<"]([^>"]+)[>"]/) do |(name)|
        found = [File.join(File.dirname(path), name), File.join("include", name)].map { |candidate| File.expand_path(candidate, "/").delete_prefix("/") }.find { |candidate| File.file?(File.join(source, candidate)) }
        next if found.nil? || files.include?(found)

        files << found
        queue << found
      end
    end

    FileUtils.rm_rf(target)
    files.sort.each do |path|
      FileUtils.mkdir_p(File.dirname(File.join(target, path)))
      FileUtils.cp(File.join(source, path), File.join(target, path))
    end

    puts "Copied #{files.size} files of Naraku into #{target}"
  end
end
