// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {MultiSigWallet} from "src/MultiSigWallet.sol";
import {DeployMultiSigWallet} from "script/DeployMultiSigWallet.s.sol";

contract MultiSigWalletTest is Test {
    MultiSigWallet multiSigWallet;
    address OWNER1 = makeAddr("owner1");
    address OWNER2 = makeAddr("owner2");
    address OWNER3 = makeAddr("owner3");
    address[] owners;
    uint256 fundingAmount = 10 ether;

    function setUp() public {
        owners.push(OWNER1);
        owners.push(OWNER2);
        owners.push(OWNER3);
        multiSigWallet = new MultiSigWallet(owners);
    }

    function testConstructor() public view {
        // Assert
        assertEq(
            (owners.length / 2) + 1,
            multiSigWallet.i_numConfirmationsRequired()
        );
        assertEq(owners, multiSigWallet.getOwners());
    }

    function testMultiSigWalletRequireAtLeastOneOwner() public {
        // Arrange
        MultiSigWallet testingContract;
        address[] memory zeroOwner;

        // Act, Assert
        vm.expectRevert(MultiSigWallet.MultiSigWallet__OwnerRequired.selector);
        testingContract = new MultiSigWallet(zeroOwner);
    }

    function testMultiSigWalletCantHaveInvalidAddress() public {
        // Arrange
        MultiSigWallet testingContract;
        address invalidAddress = address(0);
        owners.push(invalidAddress);

        // Act, Assert
        vm.expectRevert(MultiSigWallet.MultiSigWallet__InvalidAddress.selector);
        testingContract = new MultiSigWallet(owners);
    }

    function testMultiSigWalletCantHaveSameOwnersTwice() public {
        // Arrange
        MultiSigWallet testingContract;
        owners.push(OWNER1);

        // Act, Assert
        vm.expectRevert(MultiSigWallet.MultiSigWallet__AlreadyOwner.selector);
        testingContract = new MultiSigWallet(owners);
    }

    function testSubmitTransaction() public {
        // Arrange
        address to = makeAddr("to");
        uint256 value = 1e18;
        bytes memory data = "";

        // Act
        vm.prank(OWNER1);
        multiSigWallet.submitTransaction(to, value, data);
        uint256 txId = 0;
        MultiSigWallet.Transaction memory txnSubmit = multiSigWallet
            .getTransaction(txId);

        // Assert
        assertEq(txnSubmit.to, to);
        assertEq(txnSubmit.value, value);
        assertEq(txnSubmit.data, data);
        assertEq(txnSubmit.numConfirmations, 0); // Since we havent confirmed any so it will have 0 confirmation
        assertFalse(txnSubmit.executed);
    }

    function testSubmitTransactionCantBeSubmitedWithoutOwner() public {
        // Arrange
        address to = makeAddr("to");
        uint256 value = 1e18;
        bytes memory data = "";
        address DummyUser = makeAddr("DumyUser");

        // Act, Assert
        vm.prank(DummyUser);
        vm.expectRevert(MultiSigWallet.MultiSigWallet__NotOwner.selector);
        multiSigWallet.submitTransaction(to, value, data);
    }

    function testConfirmTransaction() public {
        // Arrange
        address to = makeAddr("to");
        uint256 value = 1e18;
        bytes memory data = "";
        uint256 confirmCount;

        // Act
        vm.startPrank(OWNER1);
        multiSigWallet.submitTransaction(to, value, data);
        uint256 txId = 0;
        multiSigWallet.confirmTransaction(txId);
        confirmCount++;
        vm.stopPrank();

        // Assert
        MultiSigWallet.Transaction memory txnSubmit = multiSigWallet
            .getTransaction(txId);
        assertEq(txnSubmit.numConfirmations, confirmCount);
    }

    function testInvalidTransactionCantBeConfirmed() public {
        // Arrange, Act
        uint256 txId = 0; // Invalid txn not submited
        vm.prank(OWNER1);

        // Assert
        vm.expectRevert(
            MultiSigWallet.MultiSigWallet__InvalidTransaction.selector
        );
        multiSigWallet.confirmTransaction(txId);
    }

    function testSameTransactionCantBeConfirmedMoreThanOnceBySameOwner()
        public
    {
        // Arrange
        address to = makeAddr("to");
        uint256 value = 1e18;
        bytes memory data = "";
        uint256 confirmCount;

        // Act
        vm.startPrank(OWNER1);
        multiSigWallet.submitTransaction(to, value, data);
        uint256 txId = 0;
        multiSigWallet.confirmTransaction(txId);
        confirmCount++;
        vm.stopPrank();

        // Assert
        vm.prank(OWNER1);
        vm.expectRevert(
            MultiSigWallet.MultiSigWallet__TransactionAlreadyConfirmed.selector
        );
        multiSigWallet.confirmTransaction(txId);
    }

    function testTransactionCantBeConfirmedOtherThanOwner() public {
        // Arrange
        address to = makeAddr("to");
        uint256 value = 1e18;
        bytes memory data = "";
        address invalidAddress = makeAddr("invalidAddress");

        // Act
        vm.startPrank(OWNER1);
        multiSigWallet.submitTransaction(to, value, data);
        uint256 txId = 0;
        vm.stopPrank();

        // Assert
        vm.prank(invalidAddress);
        vm.expectRevert(MultiSigWallet.MultiSigWallet__NotOwner.selector);
        multiSigWallet.confirmTransaction(txId);
    }

    function testExecuteTransaction() public {
        // Arrange
        address to = makeAddr("to");
        uint256 value = 1e18;
        bytes memory data = "";

        // Act
        vm.startPrank(OWNER1);
        multiSigWallet.submitTransaction(to, value, data);
        uint256 txId = 0;
        multiSigWallet.confirmTransaction(txId);
        vm.stopPrank();
        vm.prank(OWNER2);
        multiSigWallet.confirmTransaction(txId);

        // Assert
        vm.deal(address(multiSigWallet), fundingAmount);
        vm.prank(OWNER1);
        multiSigWallet.executeTransaction(txId);
        MultiSigWallet.Transaction memory txnSubmit = multiSigWallet
            .getTransaction(txId);
        assertTrue(txnSubmit.executed);
    }

    function testTransactionRevertIfLowWalletBalance() public {
        // Arrange
        address to = makeAddr("to");
        uint256 value = 1e18;
        bytes memory data = "";
        uint256 lessAmountThenTransactionValue = 0.1 ether;

        // Act
        vm.startPrank(OWNER1);
        multiSigWallet.submitTransaction(to, value, data);
        uint256 txId = 0;
        multiSigWallet.confirmTransaction(txId);
        vm.stopPrank();
        vm.prank(OWNER2);
        multiSigWallet.confirmTransaction(txId);

        // Assert
        vm.deal(address(multiSigWallet), lessAmountThenTransactionValue);
        vm.prank(OWNER1);
        vm.expectRevert(
            MultiSigWallet.MultiSigWallet__InsufficientBalance.selector
        );
        multiSigWallet.executeTransaction(txId);
    }

    function testInvalidTransactionCantBeExecuted() public {
        // Arrange, Act
        uint256 invalidTxId = 0; // Because txn is not submited nor confirmed

        // Assert
        vm.prank(OWNER1);
        vm.expectRevert(
            MultiSigWallet.MultiSigWallet__InvalidTransaction.selector
        );
        multiSigWallet.executeTransaction(invalidTxId);
    }

    function testTransactionCantBeExecutedWithLessConfirmationCount() public {
        // Arrange
        address to = makeAddr("to");
        uint256 value = 1e18;
        bytes memory data = "";

        // Act
        vm.startPrank(OWNER1);
        multiSigWallet.submitTransaction(to, value, data);
        uint256 txId = 0;
        multiSigWallet.confirmTransaction(txId);
        vm.stopPrank();

        // Assert
        vm.deal(address(multiSigWallet), fundingAmount);
        vm.prank(OWNER1);
        vm.expectRevert(
            MultiSigWallet.MultiSigWallet__TransactionNotApproved.selector
        );
        multiSigWallet.executeTransaction(txId);
    }

    function testDoubleSpendingNotPossibleForSameTransaction() public {
        // Arrange
        address to = makeAddr("to");
        uint256 value = 1e18;
        bytes memory data = "";

        // Act
        vm.startPrank(OWNER1);
        multiSigWallet.submitTransaction(to, value, data);
        uint256 txId = 0;
        multiSigWallet.confirmTransaction(txId);
        vm.stopPrank();
        vm.prank(OWNER2);
        multiSigWallet.confirmTransaction(txId);

        // Assert
        vm.deal(address(multiSigWallet), fundingAmount);
        vm.prank(OWNER1);
        multiSigWallet.executeTransaction(txId);

        vm.prank(OWNER2);
        vm.expectRevert(
            MultiSigWallet.MultiSigWallet__TransactionAlreadyExecuted.selector
        );
        multiSigWallet.executeTransaction(txId);
    }

    function testGetTransactionRevertsOnInvalidTransaction() public {
        uint256 invalidTxnId = 0;
        vm.expectRevert(
            MultiSigWallet.MultiSigWallet__InvalidTransaction.selector
        );
        multiSigWallet.getTransaction(invalidTxnId);
    }

    function testGetBalance() public {
        vm.deal(address(multiSigWallet), fundingAmount);
        uint256 balance = multiSigWallet.getBalance();
        assertEq(balance, fundingAmount);
    }

    function testGetOwners() public view {
        address[] memory ownersTesting = multiSigWallet.getOwners();
        assertEq(ownersTesting[0], OWNER1);
        assertEq(ownersTesting[1], OWNER2);
        assertEq(ownersTesting[2], OWNER3);
    }

    function testFallback() public {
        // Send a call with an invalid function selector to trigger fallback
        (bool success, ) = address(multiSigWallet).call{value: 1 ether}(
            hex"deadbeef"
        );
        assertTrue(success);

        // Check that the balance increased
        assertEq(address(multiSigWallet).balance, 1 ether);
    }

    function testReceive() public {
        // Expect the Deposit event from multiSigWallet
        vm.expectEmit(true, true, false, true); // Looks for next line like vm.expectRevert
        emit MultiSigWallet.Deposit(address(this), 1 ether); // This defines the expected event signature, not actually emits it

        // Now perform the call which triggers the real event
        (bool success, ) = address(multiSigWallet).call{value: 1 ether}(""); // This is the line vm.expectEmit looking for
        assertTrue(success);

        // Assert balance increased
        assertEq(address(multiSigWallet).balance, 1 ether);
    }

    function testScript() public {
        // Arrange
        MultiSigWallet testingScript;
        DeployMultiSigWallet deployer;

        // Act
        deployer = new DeployMultiSigWallet();
        testingScript = deployer.run();
        vm.deal(address(testingScript), fundingAmount);

        // Assert
        uint256 amount = testingScript.getBalance(); // We did this to check script working properly
        assertEq(amount, fundingAmount);
    }
}
