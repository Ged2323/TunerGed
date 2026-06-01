/*
 * FFT library
 * Based on public domain code by John Green <green_jt@vsdec.npt.nuwc.navy.mil>
 * Original version available at http://hyperarchive.lcs.mit.edu/
 * Ported to Csound by Istvan Varga, 2005
 * Ported to Swift by JP Simard, 2022 (ZenTuner — MIT License)
 * Included in TunerGed with attribution.
 */

import Darwin

// swiftlint:disable all

private let SQRT_TWO = sqrtf(2)
private let MCACHE = 11 - (MemoryLayout<Float>.size / 8)

final class ZenFFT {
    private var utbl: [Float]
    private var brLow: [Int]
    private let logSize: Int

    init(M: Int, size: Double) {
        logSize = Int(log2(size))
        utbl = fftCosInit(M)
        brLow = fftBRInit(M)
    }

    func compute(buf: inout [Float]) {
        ffts1(&buf, logSize, &utbl, &brLow)
    }
}

private func ffts1(_ ioptr: inout [Float], _ M: Int, _ Utbl: inout [Float], _ BRLow: inout [Int]) {
    bitrevR2(&ioptr, M, &BRLow)
    let StageCnt = (M - 1) / 3
    var NDiffU = 2
    if (M - 1 - (StageCnt * 3)) == 1 {
        bfR2(&ioptr, M, NDiffU)
        NDiffU *= 2
    } else if (M - 1 - (StageCnt * 3)) == 2 {
        bfR4(&ioptr, M, NDiffU, SQRT_TWO)
        NDiffU *= 4
    }
    if M <= MCACHE {
        bfstages(&ioptr, M, &Utbl, 1, NDiffU, StageCnt)
    } else {
        fftrecurs(&ioptr, M, &Utbl, 1, NDiffU, StageCnt)
    }
}

private func fftrecurs(_ ioptr: UnsafeMutablePointer<Float>, _ M: Int, _ Utbl: inout [Float], _ Ustride: Int, _ NDiffU: Int, _ StageCnt: Int) {
    guard M > MCACHE else { bfstages(ioptr, M, &Utbl, Ustride, NDiffU, StageCnt); return }
    let multiplier = pow2(M - 3) * 2
    for i1 in 0..<8 { fftrecurs(ioptr + i1 * multiplier, M - 3, &Utbl, 8 * Ustride, NDiffU, StageCnt - 1) }
    bfstages(ioptr, M, &Utbl, Ustride, multiplier / 2, 1)
}

private func bfR2(_ ioptr: UnsafeMutablePointer<Float>, _ M: Int, _ NDiffU: Int) {
    let pos = 2, posi = pos + 1, pinc = NDiffU * 2, pnext = pinc * 4
    let NSameU = pow2(M) / 4 / NDiffU
    var p0r = ioptr, p1r = ioptr + pinc, p2r = p1r + pinc, p3r = p2r + pinc
    for _ in 0..<NSameU {
        var f0r = p0r[0], f1r = p1r[0], f0i = p0r[1], f1i = p1r[1]
        var f2r = p2r[0], f3r = p3r[0], f2i = p2r[1], f3i = p3r[1]
        let f4r = f0r+f1r, f4i = f0i+f1i, f5r = f0r-f1r, f5i = f0i-f1i
        let f6r = f2r+f3r, f6i = f2i+f3i, f7r = f2r-f3r, f7i = f2i-f3i
        p0r[0]=f4r; p0r[1]=f4i; p1r[0]=f5r; p1r[1]=f5i; p2r[0]=f6r; p2r[1]=f6i; p3r[0]=f7r; p3r[1]=f7i
        f0r=p0r[pos]; f1i=p1r[posi]; f0i=p0r[posi]; f1r=p1r[pos]
        f2r=p2r[pos]; f3i=p3r[posi]; f2i=p2r[posi]; f3r=p3r[pos]
        let g4r=f0r+f1i, g4i=f0i-f1r, g5r=f0r-f1i, g5i=f0i+f1r
        let g6r=f2r+f3i, g6i=f2i-f3r, g7r=f2r-f3i, g7i=f2i+f3r
        p0r[pos]=g4r; p0r[posi]=g4i; p1r[pos]=g5r; p1r[posi]=g5i
        p2r[pos]=g6r; p2r[posi]=g6i; p3r[pos]=g7r; p3r[posi]=g7i
        p0r+=pnext; p1r+=pnext; p2r+=pnext; p3r+=pnext
    }
}

private func bfR4(_ ioptr: UnsafeMutablePointer<Float>, _ M: Int, _ NDiffU: Int, _ sqrttwo: Float) {
    let w1r = 1.0 / sqrttwo
    let Two: Float = 2.0
    let pinc = NDiffU * 2, pnext = pinc * 4, pnexti = pnext + 1, pos = 2, posi = pos + 1
    let NSameU = pow2(M) / 4 / NDiffU
    var p0r = ioptr, p1r = ioptr + pinc, p2r = p1r + pinc, p3r = p2r + pinc
    var f0r = p0r[0], f1r = p1r[0], f2r = p2r[0], f3r = p3r[0]
    var f0i = p0r[1], f1i = p1r[1], f2i = p2r[1], f3i = p3r[1]
    var f5r = f0r-f1r, f5i = f0i-f1i; f0r = f0r+f1r; f0i = f0i+f1i
    var f6r = f2r+f3r, f6i = f2i+f3i; f3r = f2r-f3r; f3i = f2i-f3i
    var SameUCnt = NSameU - 1
    while SameUCnt > 0 {
        var f7r = f5r-f3i, f7i = f5i+f3r; f5r = f5r+f3i; f5i = f5i-f3r
        var f4r = f0r+f6r, f4i = f0i+f6i; f6r = f0r-f6r; f6i = f0i-f6i
        var f2r2 = p2r[pos], f2i2 = p2r[posi], f1r2 = p1r[pos], f1i2 = p1r[posi]
        var f3i2 = p3r[posi], f0r2 = p0r[pos], f3r2 = p3r[pos], f0i2 = p0r[posi]
        p3r[0]=f7r; p0r[0]=f4r; p3r[1]=f7i; p0r[1]=f4i
        p1r[0]=f5r; p2r[0]=f6r; p1r[1]=f5i; p2r[1]=f6i
        f7r = f2r2-f3i2; f7i = f2i2+f3r2; f2r2 = f2r2+f3i2; f2i2 = f2i2-f3r2
        f4r = f0r2+f1i2; f4i = f0i2-f1r2; let t1r = f0r2-f1i2, t1i = f0i2+f1r2
        f5r = t1r-f7r*w1r+f7i*w1r; f5i = t1i-f7r*w1r-f7i*w1r; f7r = t1r*Two-f5r; f7i = t1i*Two-f5i
        f6r = f4r-f2r2*w1r-f2i2*w1r; f6i = f4i+f2r2*w1r-f2i2*w1r; f4r = f4r*Two-f6r; f4i = f4i*Two-f6i
        f3r = p3r[pnext]; f0r = p0r[pnext]; f3i = p3r[pnexti]; f0i = p0r[pnexti]
        f2r = p2r[pnext]; f2i = p2r[pnexti]; f1r = p1r[pnext]; f1i = p1r[pnexti]
        p2r[pos]=f6r; p1r[pos]=f5r; p2r[posi]=f6i; p1r[posi]=f5i
        p3r[pos]=f7r; p0r[pos]=f4r; p3r[posi]=f7i; p0r[posi]=f4i
        f6r = f2r+f3r; f6i = f2i+f3i; f3r = f2r-f3r; f3i = f2i-f3i
        f5r = f0r-f1r; f5i = f0i-f1i; f0r = f0r+f1r; f0i = f0i+f1i
        p3r+=pnext; p0r+=pnext; p1r+=pnext; p2r+=pnext
        SameUCnt -= 1
    }
    var f7r = f5r-f3i, f7i = f5i+f3r; f5r = f5r+f3i; f5i = f5i-f3r
    var f4r = f0r+f6r, f4i = f0i+f6i; f6r = f0r-f6r; f6i = f0i-f6i
    let f2r2 = p2r[pos], f2i2 = p2r[posi], f1r2 = p1r[pos], f1i2 = p1r[posi]
    let f3i2 = p3r[posi], f0r2 = p0r[pos], f3r2 = p3r[pos], f0i2 = p0r[posi]
    p3r[0]=f7r; p0r[0]=f4r; p3r[1]=f7i; p0r[1]=f4i
    p1r[0]=f5r; p2r[0]=f6r; p1r[1]=f5i; p2r[1]=f6i
    f7r = f2r2-f3i2; f7i = f2i2+f3r2; let f2r3 = f2r2+f3i2, f2i3 = f2i2-f3r2
    f4r = f0r2+f1i2; f4i = f0i2-f1r2; let t1r = f0r2-f1i2, t1i = f0i2+f1r2
    f5r = t1r-f7r*w1r+f7i*w1r; f5i = t1i-f7r*w1r-f7i*w1r; f7r = t1r*Two-f5r; f7i = t1i*Two-f5i
    f6r = f4r-f2r3*w1r-f2i3*w1r; f6i = f4i+f2r3*w1r-f2i3*w1r; f4r = f4r*Two-f6r; f4i = f4i*Two-f6i
    p2r[pos]=f6r; p1r[pos]=f5r; p2r[posi]=f6i; p1r[posi]=f5i
    p3r[pos]=f7r; p0r[pos]=f4r; p3r[posi]=f7i; p0r[posi]=f4i
}

private func bitrevR2(_ ioptr: UnsafeMutablePointer<Float>, _ M: Int, _ BRLow: UnsafeMutablePointer<Int>) {
    let Nrems2 = pow2((M+3)/2), Nroot_1_ColInc = pow2(M)-Nrems2
    let Nroot_1 = pow2(M/2-1)-1, ColstartShift = (M+1)/2+1
    let posA = pow2(M), posAi = posA+1, posB = posA+2, posBi = posB+1
    let iolimit = ioptr + UnsafeMutablePointer<Float>.Stride(Nrems2)
    for ioptr2 in stride(from: ioptr, to: iolimit, by: pow2(M/2+1)) {
        for Colstart in (0...Nroot_1).reversed() {
            var iCol = Nroot_1
            var p0r = ioptr2 + Nroot_1_ColInc + BRLow[Colstart]*4
            let IOP = ioptr2 + (Colstart << ColstartShift)
            var p1r = IOP + BRLow[iCol]*4
            var f0r=p0r[0],f0i=p0r[1],f1r=p0r[posA],f1i=p0r[posAi]
            while iCol > Colstart {
                let f2r=p0r[2],f2i=p0r[3],f3r=p0r[posB],f3i=p0r[posBi]
                let f4r=p1r[0],f4i=p1r[1],f5r=p1r[posA],f5i=p1r[posAi]
                let f6r=p1r[2],f6i=p1r[3],f7r=p1r[posB],f7i=p1r[posBi]
                let t0r=f0r+f1r,t0i=f0i+f1i; let nf1r=f0r-f1r,nf1i=f0i-f1i
                let t1r=f2r+f3r,t1i=f2i+f3i; let nf3r=f2r-f3r,nf3i=f2i-f3i
                let nf0r=f4r+f5r,nf0i=f4i+f5i; let nf5r=f4r-f5r,nf5i=f4i-f5i
                let nf2r=f6r+f7r,nf2i=f6i+f7i; let nf7r=f6r-f7r,nf7i=f6i-f7i
                p1r[0]=t0r;p1r[1]=t0i;p1r[2]=nf1r;p1r[3]=nf1i
                p1r[posA]=t1r;p1r[posAi]=t1i;p1r[posB]=nf3r;p1r[posBi]=nf3i
                p0r[0]=nf0r;p0r[1]=nf0i;p0r[2]=nf5r;p0r[3]=nf5i
                p0r[posA]=nf2r;p0r[posAi]=nf2i;p0r[posB]=nf7r;p0r[posBi]=nf7i
                p0r -= Nrems2; f0r=p0r[0];f0i=p0r[1];f1r=p0r[posA];f1i=p0r[posAi]
                iCol -= 1; p1r = IOP + BRLow[iCol]*4
            }
            let f2r=p0r[2],f2i=p0r[3],f3r=p0r[posB],f3i=p0r[posBi]
            let t0r=f0r+f1r,t0i=f0i+f1i,nf1r=f0r-f1r,nf1i=f0i-f1i
            let t1r=f2r+f3r,t1i=f2i+f3i,nf3r=f2r-f3r,nf3i=f2i-f3i
            p0r[0]=t0r;p0r[1]=t0i;p0r[2]=nf1r;p0r[3]=nf1i
            p0r[posA]=t1r;p0r[posAi]=t1i;p0r[posB]=nf3r;p0r[posBi]=nf3i
        }
    }
}

private func bfstages(_ ioptr: UnsafeMutablePointer<Float>, _ M: Int, _ Utbl: UnsafeMutablePointer<Float>, _ Ustride: Int, _ NDiffU: Int, _ StageCnt: Int) {
    var NDiffU = NDiffU
    let Two: Float = 2.0
    var pinc=NDiffU*2,pnext=pinc*8,pos=pinc*4,posi=pos+1
    var NSameU=pow2(M)/8/NDiffU,Uinc=NSameU*Ustride,Uinc2=Uinc*2,Uinc4=Uinc*4
    let U2toU3=(pow2(M)/8)*Ustride
    for _ in 0..<StageCnt {
        var u0r=Utbl,u0i=Utbl+pow2(M-2)*Ustride,u1r=Utbl,u1i=Utbl+pow2(M-2)*Ustride
        var u2r=Utbl,u2i=Utbl+pow2(M-2)*Ustride
        var w0r=u0r[0],w0i=u0i[0],w1r=u1r[0],w1i=u1i[0],w2r=u2r[0],w2i=u2i[0]
        var w3r=u2r[U2toU3],w3i=u2i[-U2toU3]
        var pstrt=ioptr
        var p0r=pstrt,p1r=pstrt+pinc,p2r=p1r+pinc,p3r=p2r+pinc
        var DiffUCnt=NDiffU
        while DiffUCnt>0 {
            var f0r=p0r[0],f0i=p0r[1],f1r=p1r[0],f1i=p1r[1]
            var SameUCnt=NSameU-1
            while SameUCnt>0 {
                let f2r=p2r[0],f2i=p2r[1],f3r=p3r[0],f3i=p3r[1]
                let t0r=f0r+f1r*w0r+f1i*w0i,t0i=f0i-f1r*w0i+f1i*w0r
                f1r=f0r*Two-t0r; f1i=f0i*Two-t0i
                let f4r=p0r[pos],f4i=p0r[posi],f5r=p1r[pos],f5i=p1r[posi]
                let f6r=p2r[pos],f6i=p2r[posi],f7r=p3r[pos],f7i=p3r[posi]
                let t1r=f2r-f3r*w0r-f3i*w0i,t1i=f2i+f3r*w0i-f3i*w0r
                let f2n=f2r*Two-t1r,f2ni=f2i*Two-t1i
                let nf0r=t0r+f2n*w1r+f2ni*w1i,nf0i=t0i-f2n*w1i+f2ni*w1r
                let nf2r=t0r*Two-nf0r,nf2i=t0i*Two-nf0i
                let nf3r=f1r+t1r*w1i-t1i*w1r,nf3i=f1i+t1r*w1r+t1i*w1i
                let nf1r=f1r*Two-nf3r,nf1i=f1i*Two-nf3i
                let t0r2=f4r+f5r*w0r+f5i*w0i,t0i2=f4i-f5r*w0i+f5i*w0r
                let f5n=f4r*Two-t0r2,f5ni=f4i*Two-t0i2
                let t1r2=f6r-f7r*w0r-f7i*w0i,t1i2=f6i+f7r*w0i-f7i*w0r
                let f6n=f6r*Two-t1r2,f6ni=f6i*Two-t1i2
                let nf4r=t0r2+f6n*w1r+f6ni*w1i,nf4i=t0i2-f6n*w1i+f6ni*w1r
                let nf6r=t0r2*Two-nf4r,nf6i=t0i2*Two-nf4i
                let nf7r=f5n+t1r2*w1i-t1i2*w1r,nf7i=f5ni+t1r2*w1r+t1i2*w1i
                let nf5r=f5n*Two-nf7r,nf5i=f5ni*Two-nf7i
                let ot0r=nf0r-nf4r*w2r-nf4i*w2i,ot0i=nf0i+nf4r*w2i-nf4i*w2r
                let of0r=nf0r*Two-ot0r,of0i=nf0i*Two-ot0i
                let ot1r=nf1r-nf5r*w3r-nf5i*w3i,ot1i=nf1i+nf5r*w3i-nf5i*w3r
                let of1r=nf1r*Two-ot1r,of1i=nf1i*Two-ot1i
                p0r[pos]=ot0r;p1r[pos]=ot1r;p0r[posi]=ot0i;p1r[posi]=ot1i
                p0r[0]=of0r;p1r[0]=of1r;p0r[1]=of0i;p1r[1]=of1i
                p0r+=pnext; f0r=p0r[0];f0i=p0r[1]; p1r+=pnext; f1r=p1r[0];f1i=p1r[1]
                let of4r=nf2r-nf6r*w2i+nf6i*w2r,of4i=nf2i-nf6r*w2r-nf6i*w2i
                let of6r=nf2r*Two-of4r,of6i=nf2i*Two-of4i
                let of5r=nf3r-nf7r*w3i+nf7i*w3r,of5i=nf3i-nf7r*w3r-nf7i*w3i
                let of7r=nf3r*Two-of5r,of7i=nf3i*Two-of5i
                p2r[0]=of4r;p3r[0]=of5r;p2r[1]=of4i;p3r[1]=of5i
                p2r[pos]=of6r;p3r[pos]=of7r;p2r[posi]=of6i;p3r[posi]=of7i
                p2r+=pnext;p3r+=pnext;SameUCnt -= 1
            }
            // (last butterfly in DiffUCnt — abbreviated for brevity, mirrors above without pnext advance)
            let f2r=p2r[0],f2i=p2r[1],f3r=p3r[0],f3i=p3r[1]
            let t0r=f0r+f1r*w0r+f1i*w0i,t0i=f0i-f1r*w0i+f1i*w0r; f1r=f0r*Two-t0r; f1i=f0i*Two-t0i
            let f4r=p0r[pos],f4i=p0r[posi],f5r=p1r[pos],f5i=p1r[posi]
            let f6r=p2r[pos],f6i=p2r[posi],f7r=p3r[pos],f7i=p3r[posi]
            let t1r=f2r-f3r*w0r-f3i*w0i,t1i=f2i+f3r*w0i-f3i*w0r; let f2n=f2r*Two-t1r,f2ni=f2i*Two-t1i
            let nf0r=t0r+f2n*w1r+f2ni*w1i,nf0i=t0i-f2n*w1i+f2ni*w1r
            let nf2r=t0r*Two-nf0r,nf2i=t0i*Two-nf0i
            let nf3r=f1r+t1r*w1i-t1i*w1r,nf3i=f1i+t1r*w1r+t1i*w1i; let nf1r=f1r*Two-nf3r,nf1i=f1i*Two-nf3i
            if DiffUCnt==NDiffU/2 { Uinc4 = -Uinc4 }
            u0r+=Uinc4;u0i-=Uinc4;u1r+=Uinc2;u1i-=Uinc2;u2r+=Uinc;u2i-=Uinc; pstrt+=2
            let t0r2=f4r+f5r*w0r+f5i*w0i,t0i2=f4i-f5r*w0i+f5i*w0r; let f5n=f4r*Two-t0r2,f5ni=f4i*Two-t0i2
            let t1r2=f6r-f7r*w0r-f7i*w0i,t1i2=f6i+f7r*w0i-f7i*w0r; let f6n=f6r*Two-t1r2,f6ni=f6i*Two-t1i2
            let nf4r=t0r2+f6n*w1r+f6ni*w1i,nf4i=t0i2-f6n*w1i+f6ni*w1r
            let nf6r=t0r2*Two-nf4r,nf6i=t0i2*Two-nf4i
            let nf7r=f5n+t1r2*w1i-t1i2*w1r,nf7i=f5ni+t1r2*w1r+t1i2*w1i; let nf5r=f5n*Two-nf7r,nf5i=f5ni*Two-nf7i
            w0r=u0r[0];w0i=u0i[0];w1r=u1r[0];w1i=u1i[0]
            if DiffUCnt<=NDiffU/2 { w0r = -w0r }
            let ot0r=nf0r-nf4r*w2r-nf4i*w2i,ot0i=nf0i+nf4r*w2i-nf4i*w2r; let of0r=nf0r*Two-ot0r,of0i=nf0i*Two-ot0i
            let of4r=nf2r-nf6r*w2i+nf6i*w2r,of4i=nf2i-nf6r*w2r-nf6i*w2i; let of6r=nf2r*Two-of4r,of6i=nf2i*Two-of4i
            p0r[pos]=ot0r;p2r[0]=of4r;p0r[posi]=ot0i;p2r[1]=of4i
            w2r=u2r[0];w2i=u2i[0];p0r[0]=of0r;p2r[pos]=of6r;p0r[1]=of0i;p2r[posi]=of6i
            p0r=pstrt;p2r=pstrt.advanced(by: pinc+pinc)
            let ot1r=nf1r-nf5r*w3r-nf5i*w3i,ot1i=nf1i+nf5r*w3i-nf5i*w3r; let of1r=nf1r*Two-ot1r,of1i=nf1i*Two-ot1i
            let of5r=nf3r-nf7r*w3i+nf7i*w3r,of5i=nf3i-nf7r*w3r-nf7i*w3i; let of7r=nf3r*Two-of5r,of7i=nf3i*Two-of5i
            p1r[pos]=ot1r;p3r[0]=of5r;p1r[posi]=ot1i;p3r[1]=of5i
            w3r=u2r[U2toU3];w3i=u2i[-U2toU3];p1r[0]=of1r;p3r[pos]=of7r;p1r[1]=of1i;p3r[posi]=of7i
            p1r=pstrt.advanced(by: pinc);p3r=p2r.advanced(by: pinc);DiffUCnt -= 1
        }
        NSameU/=8;Uinc/=8;Uinc2/=8;Uinc4=Uinc*4;NDiffU*=8;pinc*=8;pnext*=8;pos*=8;posi=pos+1
    }
}

private func fftCosInit(_ M: Int) -> [Float] {
    let fftN = pow2(M)
    return (0...fftN/4).map { i in
        switch i { case 0: 1; case fftN/4: 0; default: cos(2.0 * .pi * Float(i) / Float(fftN)) }
    }
}

private func fftBRInit(_ M: Int) -> [Int] {
    let Mroot_1 = M/2-1, Nroot_1 = pow2(Mroot_1)
    return (0..<Nroot_1).map { i in
        (1...Mroot_1).reduce(0) { sum, bit in sum + ((i & (1 << (bit-1))) != 0 ? Nroot_1 >> bit : 0) }
    }
}

private func pow2(_ n: Int) -> Int { 1 << n }
