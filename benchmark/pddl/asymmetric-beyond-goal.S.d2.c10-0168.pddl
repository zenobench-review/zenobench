(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 plane2 - aircraft
            person1 person2 - person
            city0 city1 city2 city3 city4 city5 city6 city7 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 7)
         (= (citythreat city2) 7)
         (= (citythreat city3) 9)
         (= (citythreat city4) 2)
         (= (citythreat city5) 2)
         (= (citythreat city6) 2)
         (= (citythreat city7) 0)
         
; city1
         (= (timeTerre city0 city1) 336)
         (route city0 city1)
         (= (timeTerre city1 city0) 336)
         (route city1 city0)
         (= (timeTerre city7 city1) 136)
         (route city7 city1)
         (= (timeTerre city1 city7) 136)
         (route city1 city7)
         (= (timeTerre city1 city2) 53)
         (route city1 city2)
         (= (timeTerre city1 city3) 22)
         (route city1 city3)
         (= (timeTerre city1 city4) 50)
         (route city1 city4)
         (= (timeTerre city1 city5) 62)
         (route city1 city5)
         (= (timeTerre city1 city6) 59)
         (route city1 city6)
         
; city2
         (= (timeTerre city0 city2) 387)
         (route city0 city2)
         (= (timeTerre city2 city0) 387)
         (route city2 city0)
         (= (timeTerre city7 city2) 188)
         (route city7 city2)
         (= (timeTerre city2 city7) 188)
         (route city2 city7)
         (= (timeTerre city2 city1) 53)
         (route city2 city1)
         (= (timeTerre city2 city3) 41)
         (route city2 city3)
         (= (timeTerre city2 city4) 33)
         (route city2 city4)
         (= (timeTerre city2 city5) 54)
         (route city2 city5)
         (= (timeTerre city2 city6) 36)
         (route city2 city6)
         
; city3
         (= (timeTerre city0 city3) 356)
         (route city0 city3)
         (= (timeTerre city3 city0) 356)
         (route city3 city0)
         (= (timeTerre city7 city3) 156)
         (route city7 city3)
         (= (timeTerre city3 city7) 156)
         (route city3 city7)
         (= (timeTerre city3 city1) 22)
         (route city3 city1)
         (= (timeTerre city3 city2) 41)
         (route city3 city2)
         (= (timeTerre city3 city4) 28)
         (route city3 city4)
         (= (timeTerre city3 city5) 40)
         (route city3 city5)
         (= (timeTerre city3 city6) 37)
         (route city3 city6)
         
; city4
         (= (timeTerre city0 city4) 384)
         (route city0 city4)
         (= (timeTerre city4 city0) 384)
         (route city4 city0)
         (= (timeTerre city7 city4) 184)
         (route city7 city4)
         (= (timeTerre city4 city7) 184)
         (route city4 city7)
         (= (timeTerre city4 city1) 50)
         (route city4 city1)
         (= (timeTerre city4 city2) 33)
         (route city4 city2)
         (= (timeTerre city4 city3) 28)
         (route city4 city3)
         (= (timeTerre city4 city5) 21)
         (route city4 city5)
         (= (timeTerre city4 city6) 9)
         (route city4 city6)
         
; city5
         (= (timeTerre city0 city5) 388)
         (route city0 city5)
         (= (timeTerre city5 city0) 388)
         (route city5 city0)
         (= (timeTerre city7 city5) 189)
         (route city7 city5)
         (= (timeTerre city5 city7) 189)
         (route city5 city7)
         (= (timeTerre city5 city1) 62)
         (route city5 city1)
         (= (timeTerre city5 city2) 54)
         (route city5 city2)
         (= (timeTerre city5 city3) 40)
         (route city5 city3)
         (= (timeTerre city5 city4) 21)
         (route city5 city4)
         (= (timeTerre city5 city6) 19)
         (route city5 city6)
         
; city6
         (= (timeTerre city0 city6) 392)
         (route city0 city6)
         (= (timeTerre city6 city0) 392)
         (route city6 city0)
         (= (timeTerre city7 city6) 192)
         (route city7 city6)
         (= (timeTerre city6 city7) 192)
         (route city6 city7)
         (= (timeTerre city6 city1) 59)
         (route city6 city1)
         (= (timeTerre city6 city2) 36)
         (route city6 city2)
         (= (timeTerre city6 city3) 37)
         (route city6 city3)
         (= (timeTerre city6 city4) 9)
         (route city6 city4)
         (= (timeTerre city6 city5) 19)
         (route city6 city5)
         
; plane init
         (at plane1 city0)
         (at plane2 city0)
         (libre plane1)
         (libre plane2)
         
; person init
         (at person1 city0)
         (at person2 city0)
         
)
(:goal (and 
         (at person1 city7)
         (at person2 city7)
         (at plane1 city7)
         (at plane2 city7)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 336 387 356 384 388 392 
; Durations (C_G side) : 
; 136 188 156 184 189 192 
; Costs : 
; 7 7 9 2 2 2 
; Central flights : 
; 0 53 22 50 62 59 
; 53 0 41 33 54 36 
; 22 41 0 28 40 37 
; 50 33 28 0 21 9 
; 62 54 40 21 0 19 
; 59 36 37 9 19 0 