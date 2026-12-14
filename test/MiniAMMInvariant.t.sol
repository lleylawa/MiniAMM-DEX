// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "forge-std/StdInvariant.sol";
import "../src/MiniAMM.sol";
import "../src/TestToken.sol";

contract MiniAMMHandler is Test {

    MiniAMM public amm;
    TestToken public tokenA;
    TestToken public tokenB;

    bool public kDecreased;

    constructor(
        MiniAMM _amm,
        TestToken _tokenA,
        TestToken _tokenB
    ) {
        amm = _amm;
        tokenA = _tokenA;
        tokenB = _tokenB;

        tokenA.approve(address(amm), type(uint256).max);
        tokenB.approve(address(amm), type(uint256).max);
    }

    // Random swap A to B
    function swapAtoB(uint256 amount) public {
        uint256 balance = tokenA.balanceOf(address(this));

        if (balance < 1 ether) return;

        amount = bound(
            amount,
            1 ether,
            balance
        );

        uint256 output = amm.getAmountOut(
            amount,
            amm.reserveA(),
            amm.reserveB()
        );

        if (output == 0) return;

        uint256 kBefore = amm.reserveA() * amm.reserveB();

        amm.swap(tokenA, amount, 0, address(this));

        uint256 kAfter = amm.reserveA() * amm.reserveB();

        if (kAfter < kBefore) {
            kDecreased = true;
        }
    }

    // Random swap B to A
    function swapBtoA(uint256 amount) public {
        uint256 balance = tokenB.balanceOf(address(this));

        if (balance < 1 ether) return;

        amount = bound(
            amount,
            1 ether,
            balance
        );

        uint256 output = amm.getAmountOut(
            amount,
            amm.reserveB(),
            amm.reserveA()
        );

        if (output == 0) return;

        uint256 kBefore = amm.reserveA() * amm.reserveB();

        amm.swap(tokenB, amount, 0, address(this));

        uint256 kAfter = amm.reserveA() * amm.reserveB();

        if (kAfter < kBefore) {
            kDecreased = true;
        }
    }

    // Random liquidity addition
    function addLiquidity(uint256 amount) public {
        uint256 balanceA = tokenA.balanceOf(address(this));
        uint256 balanceB = tokenB.balanceOf(address(this));

        if (balanceA < 1 ether || balanceB < 1 ether) return;

        amount = bound(amount, 1 ether, balanceA);

        uint256 amountB = amm.quote(
            amount,
            amm.reserveA(),
            amm.reserveB()
        );

        if (amountB == 0 || amountB > balanceB) return;

        uint256 sharesA =
            amount * amm.totalSupply() / amm.reserveA();

        uint256 sharesB =
            amountB * amm.totalSupply() / amm.reserveB();

        if (sharesA == 0 || sharesB == 0) return;

        amm.addLiquidity(amount, amountB, 0);
    }

    // Random liquidity removal
    function removeLiquidity(uint256 shares) public {
        uint256 balance = amm.balanceOf(address(this));

        if (balance < 1 ether) return;

        shares = bound(shares, 1 ether, balance);

        uint256 amountA =
            shares * amm.reserveA() / amm.totalSupply();

        uint256 amountB =
            shares * amm.reserveB() / amm.totalSupply();

        if (amountA == 0 || amountB == 0) return;

        amm.removeLiquidity(shares, 0, 0);
    }
}


contract MiniAMMInvariantTest is StdInvariant, Test {

    TestToken tokenA;
    TestToken tokenB;
    MiniAMM amm;
    MiniAMMHandler handler;

    function setUp() public {
        tokenA = new TestToken("Token A", "TKA");
        tokenB = new TestToken("Token B", "TKB");

        amm = new MiniAMM(tokenA, tokenB);

        tokenA.approve(address(amm), type(uint256).max);
        tokenB.approve(address(amm), type(uint256).max);

        amm.addLiquidity(10000 ether, 10000 ether, 0);

        handler = new MiniAMMHandler(
            amm,
            tokenA,
            tokenB
        );

        tokenA.transfer(address(handler), 100000 ether);
        tokenB.transfer(address(handler), 100000 ether);

        bytes4[] memory selectors = new bytes4[](4);

        selectors[0] = handler.swapAtoB.selector;
        selectors[1] = handler.swapBtoA.selector;
        selectors[2] = handler.addLiquidity.selector;
        selectors[3] = handler.removeLiquidity.selector;

        targetContract(address(handler));

        targetSelector(
            FuzzSelector({
                addr: address(handler),
                selectors: selectors
            })
        );
    }

    // 1. Reserve A must match actual balance
    function invariant_ReserveAConsistency() public view {
        assertEq(
            amm.reserveA(),
            tokenA.balanceOf(address(amm))
        );
    }

    // 2. Reserve B must match actual balance
    function invariant_ReserveBConsistency() public view {
        assertEq(
            amm.reserveB(),
            tokenB.balanceOf(address(amm))
        );
    }

    // 3. Minimum liquidity must remain locked
    function invariant_MinimumLiquidityLocked() public view {
        assertEq(
            amm.balanceOf(address(0xdEaD)),
            1000
        );
    }

    // 4. Total supply cannot be below locked liquidity
    function invariant_MinimumTotalSupply() public view {
        assertGe(amm.totalSupply(), 1000);
    }

    // 5. Both reserves must remain positive
    function invariant_PositiveReserves() public view {
        assertGt(amm.reserveA(), 0);
        assertGt(amm.reserveB(), 0);
    }

    // 6. Constant product cannot decrease during swaps
    function invariant_ConstantProduct() public view {
        assertFalse(handler.kDecreased());
    }
}