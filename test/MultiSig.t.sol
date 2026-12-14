
 // SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {MultiSig} from "../src/MultiSig.sol";

contract MultiSigTest is Test {
    MultiSig multisig;

    address owner1 = makeAddr("owner1");
    address owner2 = makeAddr("owner2");
    address owner3 = makeAddr("owner3");

    address recipient = makeAddr("recipient");

    function setUp() public {
        address[] memory owners = new address[](3);

        owners[0] = owner1;
        owners[1] = owner2;
        owners[2] = owner3;

        multisig = new MultiSig(owners, 2);

        // Give the MultiSig wallet 2 ETH for testing
        vm.deal(address(multisig), 2 ether);
    }

    // =====================================
    // TEST 1: INITIAL CONFIGURATION
    // =====================================

    function testInitialConfiguration() public view {
        assertEq(multisig.getOwners().length, 3);
        assertEq(multisig.requiredConfirmations(), 2);

        assertTrue(multisig.isOwner(owner1));
        assertTrue(multisig.isOwner(owner2));
        assertTrue(multisig.isOwner(owner3));
    }

    // =====================================
    // TEST 2: ONLY OWNER CAN SUBMIT
    // =====================================

    function testOnlyOwnerCanSubmit() public {
        address nonOwner = makeAddr("nonOwner");

        vm.prank(nonOwner);

        vm.expectRevert("Not an owner");

        multisig.submitTransaction(
            recipient,
            1 ether,
            ""
        );
    }

    // =====================================
    // TEST 3: SUBMIT TRANSACTION
    // =====================================

    function testSubmitTransaction() public {
        vm.prank(owner1);

        multisig.submitTransaction(
            recipient,
            1 ether,
            ""
        );

        assertEq(multisig.getTransactionCount(), 1);

        MultiSig.Transaction memory transaction =
            multisig.getTransaction(0);

        assertEq(transaction.to, recipient);
        assertEq(transaction.value, 1 ether);
        assertFalse(transaction.executed);
        assertEq(transaction.numConfirmations, 0);
    }

    // =====================================
    // TEST 4: CANNOT EXECUTE WITHOUT 2 APPROVALS
    // =====================================

    function testCannotExecuteWithoutEnoughConfirmations()
        public
    {
        vm.prank(owner1);

        multisig.submitTransaction(
            recipient,
            1 ether,
            ""
        );

        vm.prank(owner1);
        multisig.confirmTransaction(0);

        vm.prank(owner1);

        vm.expectRevert("Not enough confirmations");

        multisig.executeTransaction(0);
    }

    // =====================================
    // TEST 5: DUPLICATE CONFIRMATION
    // =====================================

    function testCannotConfirmTwice() public {
        vm.prank(owner1);

        multisig.submitTransaction(
            recipient,
            1 ether,
            ""
        );

        vm.prank(owner1);
        multisig.confirmTransaction(0);

        vm.prank(owner1);

        vm.expectRevert("Already confirmed");

        multisig.confirmTransaction(0);
    }

    // =====================================
    // TEST 6: REVOKE CONFIRMATION
    // =====================================

    function testRevokeConfirmation() public {
        vm.prank(owner1);

        multisig.submitTransaction(
            recipient,
            1 ether,
            ""
        );

        vm.prank(owner1);
        multisig.confirmTransaction(0);

        vm.prank(owner1);
        multisig.revokeConfirmation(0);

        MultiSig.Transaction memory transaction =
            multisig.getTransaction(0);

        assertEq(transaction.numConfirmations, 0);
        assertFalse(multisig.isConfirmed(0, owner1));
    }

    // =====================================
    // TEST 7: SUCCESSFUL EXECUTION
    // =====================================

    function testExecuteAfterTwoConfirmations() public {
        vm.prank(owner1);

        multisig.submitTransaction(
            recipient,
            1 ether,
            ""
        );

        vm.prank(owner1);
        multisig.confirmTransaction(0);

        vm.prank(owner2);
        multisig.confirmTransaction(0);

        vm.prank(owner3);
        multisig.executeTransaction(0);

        assertEq(recipient.balance, 1 ether);

        MultiSig.Transaction memory transaction =
            multisig.getTransaction(0);

        assertTrue(transaction.executed);
        assertEq(transaction.numConfirmations, 2);
    }

    // =====================================
    // TEST 8: CANNOT EXECUTE TWICE
    // =====================================

    function testCannotExecuteTwice() public {
        vm.prank(owner1);

        multisig.submitTransaction(
            recipient,
            1 ether,
            ""
        );

        vm.prank(owner1);
        multisig.confirmTransaction(0);

        vm.prank(owner2);
        multisig.confirmTransaction(0);

        vm.prank(owner1);
        multisig.executeTransaction(0);

        vm.prank(owner1);

        vm.expectRevert("Transaction already executed");

        multisig.executeTransaction(0);
    }
}
