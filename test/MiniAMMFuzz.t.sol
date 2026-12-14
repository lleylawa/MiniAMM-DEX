// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "../src/MiniAMM.sol";
import "../src/TestToken.sol";

contract MiniAMMFuzzTest is Test {

    TestToken tokenA;
    TestToken tokenB;
    MiniAMM amm;

    function setUp() public {
        tokenA = new TestToken("Token A", "TKA");
        tokenB = new TestToken("Token B", "TKB");

        amm = new MiniAMM(tokenA, tokenB);

        tokenA.approve(address(amm), type(uint256).max);
        tokenB.approve(address(amm), type(uint256).max);

        amm.addLiquidity(10000 ether, 10000 ether, 0);
    }

    // 1. Test quote with random values
    function testFuzz_Quote(uint256 amount) public {
        amount = bound(amount, 1, 100000 ether);

        uint256 result = amm.quote(
            amount,
            10000 ether,
            20000 ether
        );

        assertEq(result, amount * 2);
    }

    // 2. Test swap output
    function testFuzz_GetAmountOut(uint256 amount) public {
        amount = bound(amount, 1 ether, 5000 ether);

        uint256 output = amm.getAmountOut(
            amount,
            amm.reserveA(),
            amm.reserveB()
        );

        assertGt(output, 0);
        assertLt(output, amm.reserveB());
    }

    // 3. Test constant product during swap A to B
    function testFuzz_SwapAtoB(uint256 amount) public {
        amount = bound(amount, 1 ether, 5000 ether);

        uint256 kBefore = amm.reserveA() * amm.reserveB();

        amm.swap(tokenA, amount, 0, address(this));

        uint256 kAfter = amm.reserveA() * amm.reserveB();

        assertGe(kAfter, kBefore);

        assertEq(
            amm.reserveA(),
            tokenA.balanceOf(address(amm))
        );

        assertEq(
            amm.reserveB(),
            tokenB.balanceOf(address(amm))
        );
    }

    // 4. Test constant product during swap B to A
    function testFuzz_SwapBtoA(uint256 amount) public {
        amount = bound(amount, 1 ether, 5000 ether);

        uint256 kBefore = amm.reserveA() * amm.reserveB();

        amm.swap(tokenB, amount, 0, address(this));

        uint256 kAfter = amm.reserveA() * amm.reserveB();

        assertGe(kAfter, kBefore);

        assertEq(
            amm.reserveA(),
            tokenA.balanceOf(address(amm))
        );

        assertEq(
            amm.reserveB(),
            tokenB.balanceOf(address(amm))
        );
    }

    // 5. Test adding random liquidity
    function testFuzz_AddLiquidity(uint256 amount) public {
        amount = bound(amount, 1 ether, 5000 ether);

        uint256 supplyBefore = amm.totalSupply();

        amm.addLiquidity(amount, amount, 0);

        assertEq(amm.reserveA(), 10000 ether + amount);
        assertEq(amm.reserveB(), 10000 ether + amount);

        assertEq(
            amm.totalSupply(),
            supplyBefore + amount
        );
    }

    // 6. Test removing random liquidity
    function testFuzz_RemoveLiquidity(uint256 shares) public {
        shares = bound(shares, 1 ether, 9000 ether);

        uint256 supplyBefore = amm.totalSupply();

        amm.removeLiquidity(shares, 0, 0);

        assertEq(
            amm.totalSupply(),
            supplyBefore - shares
        );

        assertEq(amm.reserveA(), 10000 ether - shares);
        assertEq(amm.reserveB(), 10000 ether - shares);

        assertEq(
            amm.balanceOf(address(0xdEaD)),
            1000
        );
    }

    // 7. Test inverse swap calculation
    function testFuzz_GetAmountIn(uint256 desiredOutput) public {
        desiredOutput = bound(
            desiredOutput,
            1 ether,
            5000 ether
        );

        uint256 requiredInput = amm.getAmountIn(
            desiredOutput,
            amm.reserveA(),
            amm.reserveB()
        );

        uint256 actualOutput = amm.getAmountOut(
            requiredInput,
            amm.reserveA(),
            amm.reserveB()
        );

        assertGe(actualOutput, desiredOutput);
    }
}