#include <iostream>
#include <stdint.h>
#include <chrono>   // Timer
#include <thread>   // Multithreading
#include <vector>   // Contenedores para hilos y copias de imagen
#include <cstring>  // memcpy
#include <direct.h> // _mkdir

#define STB_IMAGE_IMPLEMENTATION
#include "stb/stb_image.h"

#define STB_IMAGE_WRITE_IMPLEMENTATION
#include "stb/stb_image_write.h"

// Number of Image channels
#define CHANNEL_NUM 3

using namespace std;
using namespace std::chrono;

// FILTROS

// Filtro 1: Invertir cores (-)
void filterInvert(unsigned char* img, int width, int start_row, int end_row) {
    for (int y = start_row; y < end_row; ++y) {
        for (int x = 0; x < width; ++x) {
            int idx = (y * width + x) * CHANNEL_NUM;
            img[idx] = 255 - img[idx];     // R
            img[idx + 1] = 255 - img[idx + 1]; // G
            img[idx + 2] = 255 - img[idx + 2]; // B
        }
    }
}

// Filtro 2: Tons de verde ( G=,  R é B em 0)
void filterGreen(unsigned char* img, int width, int start_row, int end_row) {
    for (int y = start_row; y < end_row; ++y) {
        for (int x = 0; x < width; ++x) {
            int idx = (y * width + x) * CHANNEL_NUM;
            img[idx] = 0;                  // R
            // img[idx + 1]  verde original (G)
            img[idx + 2] = 0;                  // B
        }
    }
}

// SEQUENCIAL E MULTITHREAD

void runSequential(void (*filterFunc)(unsigned char*, int, int, int),
    unsigned char* img, int width, int height) {
 
    filterFunc(img, width, 0, height);
}

void runMultithread(void (*filterFunc)(unsigned char*, int, int, int),
    unsigned char* img, int width, int height, int num_threads) {
    vector<thread> threads;
    int rows_per_thread = height / num_threads;

    for (int t = 0; t < num_threads; ++t) {
        int start_row = t * rows_per_thread;
        
        int end_row = (t == num_threads - 1) ? height : start_row + rows_per_thread;

        threads.emplace_back(filterFunc, img, width, start_row, end_row);
    }

    // Sincronizção
    for (auto& th : threads) {
        th.join();
    }
}

// main

int main() {

    // Crear carpetas de salida si no existen
    _mkdir("imagens");
    _mkdir("imagens\\Outputs");

    cout << endl;
    cout << "----------------------------------------------------------------------" << endl;
    cout << "-------------------------- PAVIC 2026 ---------------------------" << endl;
    cout << "---------------------------   UFAC   -----------------------------" << endl;
    cout << "--------------------------   TURMA 2026    ---------------------------" << endl;
    cout << endl;
    cout << "-------------------------- Programação em Image Filter -----------------" << endl;
    cout << "                     Prog. Antonio Souto Rodriguez                    " << endl;
    cout << "----------------------------------------------------------------------" << endl;
    cout << endl;

    int width, height, bpp;

    // carregar img
    auto start_1 = high_resolution_clock::now();
    unsigned char* rgb_image = stbi_load("imagens/image_tesla.jpg", &width, &height, &bpp, CHANNEL_NUM);
    auto end_1 = high_resolution_clock::now();

    if (rgb_image == NULL) {
        printf("Error in loading the image\n");
        exit(1);
    }

    size_t img_bytes = static_cast<size_t>(width) * height * CHANNEL_NUM;

    cout << "--------------------------   Load Image STB !!   ---------------------" << endl;
    auto duration_1 = duration_cast<milliseconds>(end_1 - start_1);
    cout << "Load Time: " << duration_1.count() << " ms" << endl;
    cout << "Loaded image with width: " << width << ", height: " << height
        << ", channels: " << CHANNEL_NUM << endl;
    cout << "Image size: " << img_bytes << " bytes" << endl << endl;

    // Cantidad de hilos  2, 4, 8...
    int num_threads = 8;

    // Buffers en memoria 
    vector<unsigned char> img_seq(img_bytes);
    vector<unsigned char> img_multi(img_bytes);


    // ========================================================================
    // parte 1: filtro inverter cores sequencial / multithread

    memcpy(img_seq.data(), rgb_image, img_bytes);
    memcpy(img_multi.data(), rgb_image, img_bytes);

    auto start_inv_seq = high_resolution_clock::now();
    runSequential(filterInvert, img_seq.data(), width, height);
    auto end_inv_seq = high_resolution_clock::now();
    duration<double, milli> time_inv_seq = end_inv_seq - start_inv_seq;

    auto start_inv_multi = high_resolution_clock::now();
    runMultithread(filterInvert, img_multi.data(), width, height, num_threads);
    auto end_inv_multi = high_resolution_clock::now();
    duration<double, milli> time_inv_multi = end_inv_multi - start_inv_multi;

    cout << "--- Filtro 1: Invertir Colores ---" << endl;
    cout << "Secuencial:               " << time_inv_seq.count() << " ms" << endl;
    cout << "Multithread (" << num_threads << " threads): " << time_inv_multi.count() << " ms" << endl;
    cout << "Speedup:                  " << (time_inv_seq.count() / time_inv_multi.count()) << "x" << endl << endl;

    // Salvar Invertir Coores em JPG
    auto start_write_jpg = high_resolution_clock::now();
    stbi_write_jpg("imagens/Outputs/imageJPG_Invert.jpg", width, height, CHANNEL_NUM, img_multi.data(), 100);
    auto end_write_jpg = high_resolution_clock::now();


    // ========================================================================
    // parte 2: filtro tons de verde sequencial / multithread

    memcpy(img_seq.data(), rgb_image, img_bytes);
    memcpy(img_multi.data(), rgb_image, img_bytes);

    auto start_grn_seq = high_resolution_clock::now();
    runSequential(filterGreen, img_seq.data(), width, height);
    auto end_grn_seq = high_resolution_clock::now();
    duration<double, milli> time_grn_seq = end_grn_seq - start_grn_seq;

    auto start_grn_multi = high_resolution_clock::now();
    runMultithread(filterGreen, img_multi.data(), width, height, num_threads);
    auto end_grn_multi = high_resolution_clock::now();
    duration<double, milli> time_grn_multi = end_grn_multi - start_grn_multi;

    cout << "--- Filtro 2: Tonos de Verde ---" << endl;
    cout << "Secuencial:               " << time_grn_seq.count() << " ms" << endl;
    cout << "Multithread (" << num_threads << " threads): " << time_grn_multi.count() << " ms" << endl;
    cout << "Speedup:                  " << (time_grn_seq.count() / time_grn_multi.count()) << "x" << endl << endl;

    // Salvar de Tonos de Verde em PNG
    auto start_write_png = high_resolution_clock::now();
    stbi_write_png("imagens/Outputs/ImagePNG_Green.png", width, height, CHANNEL_NUM, img_multi.data(), width * CHANNEL_NUM);
    auto end_write_png = high_resolution_clock::now();

    // time de escrita 
    auto duration_jpg = duration_cast<milliseconds>(end_write_jpg - start_write_jpg);
    auto duration_png = duration_cast<milliseconds>(end_write_png - start_write_png);

    cout << "Write image JPG (Invert) Time: " << duration_jpg.count() << " ms" << endl;
    cout << "Write image PNG (Green) Time:  " << duration_png.count() << " ms" << endl << endl;

    stbi_image_free(rgb_image);

    return 0;
}