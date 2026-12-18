# frozen_string_literal: true

require_relative("../../../../test_helper")
require "pym/shared_kernel/generic/processes/room"

module PokaYokeMutation
  # How many red rabbit tests a worker has room for, and what takes it when it
  # waits for another.
  class RoomTest < Minitest::Test
    parallelize_me!

    Room = SharedKernel::Generic::Processes::Room
    private_constant(:Room)

    def free_after?(room, times)
      times.times { room.use }
      room.free?
    end

    def test_a_room_has_space_until_its_limit_is_used
      assert_equal([true, false], [free_after?(Room.new(2), 1), free_after?(Room.new(2), 2)])
    end

    def test_a_room_of_zero_never_fills
      assert(free_after?(Room.new(0), 1_000))
    end

    def test_a_resting_worker_goes_to_the_block
      rested = []
      room = Room.new(1) { |worker| rested << worker }
      room.rest(:worker)

      assert_equal([:worker], rested)
    end

    def test_a_room_without_a_block_rests_nothing
      assert_nil(Room.new(1).rest(:worker))
    end
  end
end
