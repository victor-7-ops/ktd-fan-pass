// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {KtdFanPass} from "../src/KtdFanPass.sol";

contract KtdFanPassTest is Test {
    KtdFanPass pass;
    uint256 price;

    address owner = address(this);
    address alice = address(0xA11CE);
    address bob = address(0xB0B);

    function setUp() public {
        pass = new KtdFanPass();
        price = pass.price();
        vm.deal(alice, 10 ether);
        vm.deal(bob, 10 ether);
    }

    function test_MintSucceedsAtExactPrice() public {
        vm.prank(alice);
        pass.mint{value: price}();
        assertEq(pass.balanceOf(alice), 1);
        assertEq(pass.totalMinted(), 1);
    }

    function test_MintSucceedsWithOverpayment() public {
        vm.prank(alice);
        pass.mint{value: price + 1 ether}();
        assertEq(pass.balanceOf(alice), 1);
    }

    function test_MintRevertsOnUnderpayment() public {
        vm.prank(alice);
        vm.expectRevert(KtdFanPass.InsufficientPayment.selector);
        pass.mint{value: price - 1}();
    }

    function test_MintRevertsAtSupplyCap() public {
        for (uint256 i = 0; i < pass.MAX_SUPPLY(); i++) {
            address minter = address(uint160(i + 1000));
            vm.deal(minter, 1 ether);
            vm.prank(minter);
            pass.mint{value: price}();
        }
        assertEq(pass.totalMinted(), pass.MAX_SUPPLY());

        vm.prank(alice);
        vm.expectRevert(KtdFanPass.SupplyCapReached.selector);
        pass.mint{value: price}();
    }

    function test_WithdrawRevertsForNonOwner() public {
        vm.prank(alice);
        pass.mint{value: price}();

        vm.prank(bob);
        vm.expectRevert(abi.encodeWithSignature("OwnableUnauthorizedAccount(address)", bob));
        pass.withdraw();
    }

    function test_WithdrawTransfersFullBalance() public {
        vm.prank(alice);
        pass.mint{value: price}();

        uint256 ownerBalanceBefore = owner.balance;
        uint256 contractBalance = address(pass).balance;
        assertEq(contractBalance, price);

        pass.withdraw();

        assertEq(address(pass).balance, 0);
        assertEq(owner.balance, ownerBalanceBefore + contractBalance);
    }

    function test_HasPassTrueAfterMint() public {
        vm.prank(alice);
        pass.mint{value: price}();
        assertTrue(pass.hasPass(alice));
    }

    function test_HasPassFalseWithoutMint() public view {
        assertFalse(pass.hasPass(bob));
    }

    function test_TokenURIReturnsMetadataURI() public {
        vm.prank(alice);
        pass.mint{value: price}();
        assertEq(pass.tokenURI(1), "https://ktd.example/metadata.json");
    }

    function test_TokenURIRevertsForNonexistentToken() public {
        vm.expectRevert();
        pass.tokenURI(1);
    }

    function test_WithdrawRevertsIfOwnerRejectsETH() public {
        RejectingOwner rejecter = new RejectingOwner();
        vm.prank(address(rejecter));
        KtdFanPass rejectingPass = new KtdFanPass();

        vm.prank(alice);
        rejectingPass.mint{value: price}();

        vm.prank(address(rejecter));
        vm.expectRevert(KtdFanPass.WithdrawFailed.selector);
        rejectingPass.withdraw();
    }

    receive() external payable {}
}

contract RejectingOwner {
    // No receive/fallback — any ETH sent here reverts.
}
