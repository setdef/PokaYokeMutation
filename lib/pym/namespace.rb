# frozen_string_literal: true

module PokaYokeMutation
  def self.const_added(name)
    super
    # Every constant of PokaYokeMutation is private from the moment it is defined, except VERSION
    # and Active, which code outside the gem reads. A module such as SharedKernel is opened by many
    # files, and a process loads only the files it uses, so a private_constant call would have to be
    # in each of them. The hook needs only this file, which every entry file requires first.
    private_constant(name) unless %i[VERSION Active].include?(name)
  end
  private_class_method(:const_added)

  # @dynamic self.main
end
