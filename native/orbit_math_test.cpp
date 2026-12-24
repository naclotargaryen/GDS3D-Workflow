#include "math/Maths.h"
#include <stdio.h>

int main() {
    VECTOR3D pivot(1240, -735, 42), camera(1400, -560, 1900);
    MATRIX4X4 rx, rz;
    rx.SetRotationAxis(-37, VECTOR3D(1,0,0));
    rz.SetRotationAxis(23, VECTOR3D(0,0,1));
    VECTOR3D target = (rx * rz) * (pivot - camera);
    float maxError=0;
    for(int pitch=-720; pitch<=720; pitch+=15) {
        for(int yaw=-360; yaw<=360; yaw+=15) {
            rx.SetRotationAxis(float(pitch), VECTOR3D(1,0,0));
            rz.SetRotationAxis(float(yaw), VECTOR3D(0,0,1));
            MATRIX4X4 rotation=rx*rz;
            VECTOR3D newCamera=pivot-rotation.GetInverseRotatedVector3D(target);
            VECTOR3D after=rotation*(pivot-newCamera);
            float error=(after-target).GetLength();
            if(error>maxError) maxError=error;
            if(error>0.01f) { printf("FAIL: pivot drift %f\n",error); return 1; }
        }
    }
    printf("PASS: 4753 orientations, including underside and off-center pivot; max eye-space drift=%f\n", maxError);
    const float views[7][5] = {
        {0,0,0,0,1}, {180,0,0,0,-1},
        {-90,0,0,-1,0}, {-90,180,0,1,0},
        {-90,90,-1,0,0}, {-90,-90,1,0,0},
        {-54.73561f,45,-0.5773503f,-0.5773503f,0.5773503f}
    };
    for(int i=0;i<7;++i) {
        rx.SetRotationAxis(views[i][0],VECTOR3D(1,0,0));
        rz.SetRotationAxis(views[i][1],VECTOR3D(0,0,1));
        MATRIX4X4 rotation=rx*rz;
        VECTOR3D direction=rotation.GetInverseRotatedVector3D(VECTOR3D(0,0,1));
        if((direction-VECTOR3D(views[i][2],views[i][3],views[i][4])).GetLength()>0.0001f) {
            printf("FAIL: preset direction %d\n",i); return 1;
        }
        VECTOR3D newCamera=pivot-rotation.GetInverseRotatedVector3D(target);
        if((rotation*(pivot-newCamera)-target).GetLength()>0.01f) {
            printf("FAIL: preset pivot %d\n",i); return 1;
        }
    }
    printf("PASS: all seven preset directions and off-center pivot preservation\n");
    return 0;
}
