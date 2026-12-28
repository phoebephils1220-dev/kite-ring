// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";

import {GoodBuildContext} from "./goodbuild/GoodBuildContext.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

error AlreadySetUp();
error NotForThisWallet();
error CheckTheDetails();
error NotOpenRightNow();
error AlreadyDone();
error NothingToCollect();

abstract contract StudioApp is ReentrancyGuard, GoodBuildContext {
    using SafeERC20 for IERC20;

    IERC20 public immutable gd;
    /// The person this app belongs to: their own wallet, passed in, because GoodBuild's daily contract deploys it.
    address public publisher;
    /// G$ this app holds for people. Never more than its balance.
    uint256 public held;

    event MoneyIn(address indexed from, uint256 amount);
    event MoneyOut(address indexed to, uint256 amount);

    constructor(IERC20 gd_, address publisher_) {
        gd = gd_;
        if (publisher_ != address(0)) _start(publisher_);
    }

    /// Runs only while a pointer to the master is being created: a contract has no code until its creation ends.
    function setUp(address publisher_) external {
        if (address(this).code.length != 0 || publisher_ == address(0)) revert AlreadySetUp();
        _start(publisher_);
    }

    function _start(address publisher_) private {
        publisher = publisher_;
        _begin();
    }

    function _begin() internal virtual {}

    modifier onlyPublisher() {
        if (_msgSender() != publisher) revert NotForThisWallet();
        _;
    }

    function _take(uint256 amount) internal {
        if (amount == 0) revert CheckTheDetails();
        held += amount;
        emit MoneyIn(_msgSender(), amount);
        gd.safeTransferFrom(_msgSender(), address(this), amount);
    }

    function _give(address to, uint256 amount) internal {
        if (amount == 0) return;
        held -= amount;
        emit MoneyOut(to, amount);
        gd.safeTransfer(to, amount);
    }

    function _words(string calldata text) internal pure {
        if (bytes(text).length == 0 || bytes(text).length > 96) revert CheckTheDetails();
    }

    /// Longer writing: a page, a pitch, a message.
    function _long(string calldata text) internal pure {
        if (bytes(text).length == 0 || bytes(text).length > 280) revert CheckTheDetails();
    }

    /// Which records a page holds, newest first: the place after its newest one, and how many it has.
    function _page(uint256 count, uint256 back, uint256 size) internal pure returns (uint256 top, uint256 shown) {
        top = back > count / size ? 0 : count - back * size;
        shown = _min(top, size);
    }

    function _pages(uint256 count, uint256 size) internal pure returns (uint256) { return count == 0 ? 1 : (count + size - 1) / size; }

    function _min(uint256 a, uint256 b) internal pure returns (uint256) {
        return a < b ? a : b;
    }
}

contract KiteRing81f4 is StudioApp {
    constructor(IERC20 gd_, address publisher_) StudioApp(gd_, publisher_) {}

    error RingIsFull();
    error RingIsStillRunning();
    error SomeoneHasNotPaid();

    struct Seat { address who; bool paid; bool deposit; }
    struct Look { uint256 time; uint256 share; uint256 seats; uint256 period; uint256 turn; uint256 due; uint256 pot; bool mine; Seat[] people; }

    uint256 public share;
    uint256 public seats;
    uint256 public period;
    uint256 public season;
    /// 0 while the ring fills, then 1 to seats, then seats + 1 when it is finished.
    uint256 public turn;
    uint256 public due;
    uint256 public pot;
    mapping(uint256 => address[]) private people;
    mapping(uint256 => mapping(address => bool)) public joined;
    mapping(uint256 => mapping(address => uint256)) public deposits;
    mapping(uint256 => mapping(uint256 => mapping(address => bool))) public paid;

    function openRing(uint256 share_, uint256 seats_, uint256 days_) external onlyPublisher {
        if (season != 0 && turn <= seats && people[season].length != 0) revert RingIsStillRunning();
        if (share_ == 0 || seats_ < 2 || seats_ > 12 || days_ == 0 || days_ > 60) revert CheckTheDetails();
        ++season;
        (share, seats, period, turn) = (share_, seats_, days_ * 1 days, 0);
    }

    function join() external nonReentrant {
        if (season == 0 || turn != 0) revert NotOpenRightNow();
        address me = _msgSender();
        if (joined[season][me]) revert AlreadyDone();
        if (people[season].length >= seats) revert RingIsFull();
        joined[season][me] = true;
        people[season].push(me);
        deposits[season][me] = share;
        if (people[season].length == seats) (turn, due) = (1, block.timestamp + period);
        _take(share);
    }

    function leave() external nonReentrant {
        address me = _msgSender();
        if (turn != 0 || !joined[season][me]) revert NotOpenRightNow();
        address[] storage list = people[season];
        for (uint256 i; i < list.length; ++i) {
            if (list[i] == me) { list[i] = list[list.length - 1]; list.pop(); break; }
        }
        joined[season][me] = false;
        uint256 back = deposits[season][me];
        deposits[season][me] = 0;
        _give(me, back);
    }

    function payShare() external nonReentrant {
        address me = _msgSender();
        if (turn == 0 || turn > seats) revert NotOpenRightNow();
        if (!joined[season][me]) revert NotForThisWallet();
        if (paid[season][turn][me]) revert AlreadyDone();
        paid[season][turn][me] = true;
        pot += share;
        _take(share);
    }

    /// Anyone may move the ring on once everyone has paid, or once the turn's time is up.
    function closeTurn() external nonReentrant {
        if (turn == 0 || turn > seats) revert NotOpenRightNow();
        bool late = block.timestamp >= due;
        address[] storage list = people[season];
        for (uint256 i; i < list.length; ++i) {
            if (paid[season][turn][list[i]]) continue;
            if (!late) revert SomeoneHasNotPaid();
            pot += deposits[season][list[i]];
            deposits[season][list[i]] = 0;
        }
        uint256 out = pot;
        address next = list[turn - 1];
        pot = 0;
        ++turn;
        due = block.timestamp + period;
        _give(next, out);
        if (turn <= seats) return;
        // The ring is complete: every deposit that was never needed goes home.
        for (uint256 i; i < list.length; ++i) {
            uint256 back = deposits[season][list[i]];
            deposits[season][list[i]] = 0;
            _give(list[i], back);
        }
    }

    function look(address user) external view returns (Look memory v) {
        address[] storage list = people[season];
        v = Look(block.timestamp, share, seats, period, turn, due, pot, joined[season][user], new Seat[](list.length));
        for (uint256 i; i < list.length; ++i) v.people[i] = Seat(list[i], paid[season][turn][list[i]], deposits[season][list[i]] != 0);
    }
}
