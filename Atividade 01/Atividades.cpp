// Atividades.cpp : Este arquivo contém a função 'main'. A execução do programa começa e termina ali.
//

#include <iostream>
#include <fstream>
#include <cmath>

using namespace std;

int main() {

	// Ruta relativa
	ofstream image("imagens\\ppm_criada.ppm");

	if (!image.is_open()) {
		return 1;
	}

    int W = 100, H = 70;
    image << "P3" << endl;
    image << W << " " << H << endl;
    image << "255" << endl;

    // Centro y dimensiones
    int cx = W / 2, cy = H / 2;
    int romboW = 45, romboH = 30;  // mitades del rombo
    int circR = 15;                 // radio del círculo

    for (int y = 0; y < H; y++) {
        for (int x = 0; x < W; x++) {
            // Fondo verde
            int r = 0, g = 156, b = 59;

            // Verificar si está dentro del rombo amarillo
            // Ecuación: |x-cx|/romboW + |y-cy|/romboH <= 1
            float dx = abs(x - cx) / (float)romboW;
            float dy = abs(y - cy) / (float)romboH;

            if (dx + dy <= 1.0) {
                r = 255; g = 223; b = 0;  // amarillo
            }

            // Verificar si está dentro del círculo azul
            float distX = x - cx;
            float distY = y - cy;
            if (distX * distX + distY * distY <= circR * circR) {
                r = 0; g = 39; b = 118;  // azul

                // Linha branca
                if (abs(distY - 0.2 * distX) <= 1.2) {
                    r = 255; g = 255; b = 255;  // branco
                }
            }

            image << r << " " << g << " " << b << endl;
        }
    }

	image.close(); // liberar la memoria

	cout << "Imagen creada: imagens\\ppm_criada.ppm" << endl;

	return 0;
}
