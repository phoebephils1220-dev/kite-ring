// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test, Actor} from "@goodbuild/Test.sol";
import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";

interface PaymentObserver { function onFixturePayment() external; }

contract CallbackDollar is ERC20 {
    PaymentObserver private observer;
    uint256 public callbacks;

    constructor() ERC20("Test Dollar", "TEST") {}
    function mint(address to, uint256 amount) external { _mint(to, amount); }
    function observe(PaymentObserver next) external { observer = next; }

    function _update(address from, address to, uint256 amount) internal override {
        super._update(from, to, amount);
        PaymentObserver next = observer;
        if (address(next) != address(0)) {
            delete observer;
            ++callbacks;
            next.onFixturePayment();
        }
    }
}

import {KiteRing81f4} from "../KiteRing81f4.sol";

contract KiteRing81f4Test is Test, PaymentObserver {
    CallbackDollar private gd;
    KiteRing81f4 private app;
    Actor private guest;
    Actor private another;
    bool private nestedBlocked;

    function setUp() public {
        gd = new CallbackDollar();
        app = new KiteRing81f4(gd, address(this));
        guest = newActor();
        another = newActor();
        gd.mint(address(this), 10000 ether);
        gd.mint(address(guest), 10000 ether);
        gd.approve(address(app), 10000 ether);
        app.openRing(200 ether, 3, 7);
    }

    function testExploitUnauthorizedCall() public {
        app.join();
        expectRevert(guest, address(app), abi.encodeCall(app.openRing, (1 ether, 2, 1)), "only the organiser opens a ring");
        expectRevert(guest, address(app), abi.encodeCall(app.leave, ()), "a stranger has no deposit to take");
        assertEq(app.held(), 200 ether, "the deposit stays");
    }

    function testExploitReentrancy() public {
        gd.observe(this);
        app.join();
        assertEq(gd.callbacks(), 1, "ERC20 observer ran during payment");
        assertTrue(nestedBlocked, "the nested operation was blocked");
        assertEq(app.held(), 200 ether, "one deposit taken");
    }

    function onFixturePayment() external {
        require(msg.sender == address(gd));
        try app.join() {} catch { nestedBlocked = true; }
    }

    function testOwnerIsTheWalletPassedIn() public {
        assertEq(app.publisher(), address(this), "the wallet passed in is the publisher");
    }

    
}
