
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "../src/MiniAMM.sol";
import "../src/TestToken.sol";

contract MiniAMMUnitTest is Test {

    TestToken tokenA;
    TestToken tokenB;
    MiniAMM amm;

    function setUp() public {
        tokenA = new TestToken("Token A", "TKA");
        tokenB = new TestToken("Token B", "TKB");

        amm = new MiniAMM(tokenA, tokenB);

        tokenA.approve(address(amm), type(uint256).max);
        tokenB.approve(address(amm), type(uint256).max);
    }

    function createPool() internal {
        amm.addLiquidity(10000 ether, 10000 ether, 0);
    }

    // Test 1: Small swap
    function testAmountOutSmall() public {
        assertEq(amm.getAmountOut(100, 1000, 1000), 90);
    }

    // Test 2: Medium swap
    function testAmountOutMedium() public {
        assertEq(amm.getAmountOut(500, 1000, 1000), 332);
    }

    // Test 3: Large swap
    function testAmountOutLarge() public {
        assertEq(amm.getAmountOut(1000, 1000, 1000), 499);
    }

    // Test 4: Different reserves
    function testAmountOutDifferentReserves() public {
        assertEq(amm.getAmountOut(100, 1000, 2000), 181);
    }

    // Test 5: Output rounded down to zero
    function testAmountOutRounding() public {
        assertEq(amm.getAmountOut(1, 1000, 1000), 0);
    }

    // Test 6: First liquidity deposit
    function testFirstDeposit() public {
        createPool();

        assertEq(amm.reserveA(), 10000 ether);
        assertEq(amm.reserveB(), 10000 ether);
        assertEq(amm.totalSupply(), 10000 ether);

        assertEq(
            amm.balanceOf(address(this)),
            10000 ether - 1000
        );

        assertEq(amm.balanceOf(amm.DEAD()), 1000);
    }

    // Test 7: Second proportional deposit
    function testSecondDeposit() public {
        createPool();

        amm.addLiquidity(1000 ether, 1000 ether, 0);

        assertEq(amm.reserveA(), 11000 ether);
        assertEq(amm.reserveB(), 11000 ether);
        assertEq(amm.totalSupply(), 11000 ether);
    }

    // Test 8: Excess Token B must not be taken
    function testUnbalancedDeposit() public {
        createPool();

        uint256 balanceBefore = tokenB.balanceOf(address(this));

        (uint256 usedA, uint256 usedB, uint256 shares) =
            amm.addLiquidity(1000 ether, 2000 ether, 0);

        assertEq(usedA, 1000 ether);
        assertEq(usedB, 1000 ether);
        assertEq(shares, 1000 ether);

        assertEq(
            balanceBefore - tokenB.balanceOf(address(this)),
            1000 ether
        );
    }

    // Test 9: Partial liquidity withdrawal
    function testPartialWithdrawal() public {
        createPool();

        (uint256 amountA, uint256 amountB) =
            amm.removeLiquidity(1000 ether, 0, 0);

        assertEq(amountA, 1000 ether);
        assertEq(amountB, 1000 ether);

        assertEq(amm.reserveA(), 9000 ether);
        assertEq(amm.reserveB(), 9000 ether);
    }

    // Test 10: Last liquidity provider
    function testLastProviderWithdrawal() public {
        createPool();

        uint256 shares = amm.balanceOf(address(this));

        amm.removeLiquidity(shares, 0, 0);

        assertEq(amm.balanceOf(address(this)), 0);
        assertEq(amm.totalSupply(), 1000);
        assertEq(amm.balanceOf(amm.DEAD()), 1000);

        assertEq(amm.reserveA(), 1000);
        assertEq(amm.reserveB(), 1000);
    }

    // Test 11: Swap Token A to Token B
    function testSwapAtoB() public {
        createPool();

        uint256 beforeB = tokenB.balanceOf(address(this));

        uint256 output = amm.swap(
            tokenA, 1000 ether, 0, address(this)
        );

        assertGt(output, 0);
        assertEq(
            tokenB.balanceOf(address(this)) - beforeB,
            output
        );

        assertEq(amm.reserveA(), 11000 ether);
        assertEq(amm.reserveB(), 10000 ether - output);
    }

    // Test 12: Swap Token B to Token A
    function testSwapBtoA() public {
        createPool();

        uint256 beforeA = tokenA.balanceOf(address(this));

        uint256 output = amm.swap(
            tokenB, 1000 ether, 0, address(this)
        );

        assertGt(output, 0);
        assertEq(
            tokenA.balanceOf(address(this)) - beforeA,
            output
        );

        assertEq(amm.reserveB(), 11000 ether);
        assertEq(amm.reserveA(), 10000 ether - output);
    }

    // Test 13: Slippage protection
    function testSlippageProtection() public {
        createPool();

        vm.expectRevert();

        amm.swap(
            tokenA,
            1000 ether,
            2000 ether,
            address(this)
        );

        assertEq(amm.reserveA(), 10000 ether);
        assertEq(amm.reserveB(), 10000 ether);
    }

    // Test 14: Zero input
    function testZeroInput() public {
        vm.expectRevert();
        amm.getAmountOut(0, 1000, 1000);
    }

    // Test 15: Direct transfer does not change reserves
    function testDirectTransfer() public {
        createPool();

        tokenA.transfer(address(amm), 500 ether);

        assertEq(amm.reserveA(), 10000 ether);

        assertEq(
            tokenA.balanceOf(address(amm)),
            10500 ether
        );
    }
}
